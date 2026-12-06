// Expression and partial indexes built by parallel workers, for #9280.
// Built by test.py against the engine under test.  usage: parindex <new database file> <workers>
// The session sets its time zone to +12:00 and DECFLOAT rounding to DOWN, then builds the indexes; every
// row must be found through each index as it is with a natural scan. Prints "ok <name>" / "FAIL <name>: ...".
#include <firebird/Interface.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>

using namespace Firebird;

static IMaster* master = fb_get_master_interface();
static IUtil* utl = master->getUtilInterface();

static void exec(ThrowStatusWrapper& st, IAttachment* att, ITransaction* tra, const char* sql)
{
	att->execute(&st, tra, 0, sql, 3, nullptr, nullptr, nullptr, nullptr);
}

static long long count(ThrowStatusWrapper& st, IAttachment* att, ITransaction* tra, const std::string& sql)
{
	IResultSet* rs = att->openCursor(&st, tra, 0, sql.c_str(), 3, nullptr, nullptr, nullptr, nullptr, 0);
	IMessageMetadata* meta = rs->getMetadata(&st);
	unsigned char buf[64];
	rs->fetchNext(&st, buf);
	long long n = *(ISC_INT64*) (buf + meta->getOffset(&st, 0));
	meta->release();
	rs->close(&st);
	return n;
}

int main(int argc, char** argv)
{
	const int workers = atoi(argv[2]);
	ThrowStatusWrapper st(master->getStatus());
	int failed = 0;
	try
	{
		IXpbBuilder* dpb = utl->getXpbBuilder(&st, IXpbBuilder::DPB, nullptr, 0);
		dpb->insertString(&st, isc_dpb_user_name, "SYSDBA");
		dpb->insertInt(&st, isc_dpb_page_size, 4096);
		dpb->insertInt(&st, isc_dpb_parallel_workers, workers);
		IAttachment* att = master->getDispatcher()->createDatabase(&st, argv[1],
			dpb->getBufferLength(&st), dpb->getBuffer(&st));
		ITransaction* tra = att->startTransaction(&st, 0, nullptr);
		exec(st, att, tra, "create table t (id int, z timestamp with time zone, d decfloat(16), "
			"pad varchar(1000) character set octets)");
		tra->commitRetaining(&st);
		// enough rows for several pointer pages, or a single worker does the whole scan
		exec(st, att, tra, "execute block as declare n int = 0; begin while (n < 30000) do begin "
			"insert into t values (:n, timestamp '2024-01-01 00:00:00 +00:00', 2.5, "
			"cast(rpad(hex_encode(gen_uuid()), 1000, hex_encode(gen_uuid())) as varchar(1000) character set octets)); "
			"n = n + 1; end end");
		tra->commitRetaining(&st);

		const long long pps = count(st, att, tra, "select count(*) from rdb$pages p join rdb$relations r "
			"on r.rdb$relation_id = p.rdb$relation_id where r.rdb$relation_name = 'T' and p.rdb$page_type = 4");
		printf("%s pointer-pages: %lld\n", pps > 1 ? "ok" : "FAIL", pps);
		failed += pps <= 1;

		exec(st, att, tra, "set time zone '+12:00'");
		exec(st, att, tra, "set decfloat round down");
		exec(st, att, tra, "create index iz on t computed by (cast(z as timestamp))");
		exec(st, att, tra, "create index idf on t computed by (cast(d as integer))");
		exec(st, att, tra, "create index ip on t (id) where cast(d as integer) = 2");
		tra->commitRetaining(&st);

		struct { const char* name; const char* where; const char* index; } checks[] = {
			{ "9280-time-zone-expression", "cast(z as timestamp) = timestamp '2024-01-01 12:00:00'", "iz" },
			{ "9280-decfloat-round-expression", "cast(d as integer) = 2", "idf" },
			{ "9280-decfloat-round-partial", "cast(d as integer) = 2 and id >= 0", "ip" },
		};
		for (const auto& c : checks)
		{
			const long long natural = count(st, att, tra,
				std::string("select count(*) from t where ") + c.where + " plan (t natural)");
			const long long indexed = count(st, att, tra,
				std::string("select count(*) from t where ") + c.where + " plan (t index (" + c.index + "))");
			const bool ok = natural == 30000 && indexed == natural;
			printf("%s %s: natural %lld, index %lld\n", ok ? "ok" : "FAIL", c.name, natural, indexed);
			failed += !ok;
		}

		tra->commit(&st);
		att->detach(&st);

		// A new session on default settings: the pooled workers must have given back the +12:00 / DOWN
		// session they were lent, so this index is built in the default time zone, like a natural scan.
		IXpbBuilder* dpb2 = utl->getXpbBuilder(&st, IXpbBuilder::DPB, nullptr, 0);
		dpb2->insertString(&st, isc_dpb_user_name, "SYSDBA");
		dpb2->insertInt(&st, isc_dpb_parallel_workers, workers);
		att = master->getDispatcher()->attachDatabase(&st, argv[1], dpb2->getBufferLength(&st), dpb2->getBuffer(&st));
		tra = att->startTransaction(&st, 0, nullptr);
		exec(st, att, tra, "create index iz2 on t computed by (cast(z as timestamp) + 0)");
		tra->commitRetaining(&st);
		{
			const char* where = "cast(z as timestamp) + 0 = cast(timestamp '2024-01-01 00:00:00 +00:00' as timestamp)";
			const long long natural = count(st, att, tra, std::string("select count(*) from t where ") + where + " plan (t natural)");
			const long long indexed = count(st, att, tra, std::string("select count(*) from t where ") + where + " plan (t index (iz2))");
			const bool ok = natural == 30000 && indexed == natural;
			printf("%s workers-give-session-back: natural %lld, index %lld\n", ok ? "ok" : "FAIL", natural, indexed);
			failed += !ok;
		}
		tra->commit(&st);
		att->dropDatabase(&st);
	}
	catch (const FbException& e)
	{
		char msg[512];
		utl->formatStatus(msg, sizeof msg, e.getStatus());
		printf("FAIL setup: %s\n", msg);
		return 1;
	}
	return failed ? 1 : 0;
}
