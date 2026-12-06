// Message items with charset CS_dynamic (127) on a UTF8 attachment, for #9222.
// Built by test.py against the engine under test.  usage: dyntext <database>
// A wire driver that sends plain blr_text / blr_varying gets CS_dynamic on the server; through the API the
// same comes from setting a column's charset to 127. Up to 5.0 the server treated such items as NONE (bytes
// as they are); 6.0 lost that and reads them as the connection charset.
// Prints "ok <name>" or "FAIL <name>: <detail>" per check.
#include <firebird/Interface.h>
#include <cstdio>
#include <cstring>
#include <string>

using namespace Firebird;

static IMaster* master = fb_get_master_interface();
static IUtil* utl = master->getUtilInterface();
static int failed = 0;

static std::string errText(const FbException& e)
{
	char msg[512];
	utl->formatStatus(msg, sizeof msg, e.getStatus());
	for (char* p = msg; *p; ++p)
		if (*p == '\n')
			*p = ' ';
	return msg;
}

static void report(const char* name, bool ok, const std::string& detail)
{
	printf("%s %s%s%s\n", ok ? "ok" : "FAIL", name, detail.empty() ? "" : ": ", detail.c_str());
	failed += !ok;
}

// Select one text column with its charset set to 127, return the bytes (varying or text as described).
static std::string fetchDynamic(ThrowStatusWrapper& st, IAttachment* att, ITransaction* tra, const char* sql)
{
	IStatement* stmt = att->prepare(&st, tra, 0, sql, 3, IStatement::PREPARE_PREFETCH_METADATA);
	IMessageMetadata* meta = stmt->getOutputMetadata(&st);
	IMetadataBuilder* b = meta->getBuilder(&st);
	b->setCharSet(&st, 0, 127);
	IMessageMetadata* dyn = b->getMetadata(&st);
	b->release();
	unsigned char buf[512] = {};
	IResultSet* rs = stmt->openCursor(&st, tra, nullptr, nullptr, dyn, 0);
	std::string out;
	if (rs->fetchNext(&st, buf) == IStatus::RESULT_OK)
	{
		const unsigned char* p = buf + dyn->getOffset(&st, 0);
		if (dyn->getType(&st, 0) == SQL_VARYING)
			out.assign((const char*) p + 2, *(const unsigned short*) p);
		else
			out.assign((const char*) p, dyn->getLength(&st, 0));
	}
	rs->close(&st);
	dyn->release();
	meta->release();
	stmt->free(&st);
	return out;
}

static void checkFetch(ThrowStatusWrapper& st, IAttachment* att, ITransaction* tra, const char* name,
	const char* sql, const std::string& want)
{
	try
	{
		const std::string got = fetchDynamic(st, att, tra, sql);
		report(name, got == want, got == want ? "" : "got '" + got + "'");
	}
	catch (const FbException& e)
	{
		report(name, false, errText(e));
	}
}

int main(int argc, char** argv)
{
	ThrowStatusWrapper st(master->getStatus());
	try
	{
		IXpbBuilder* dpb = utl->getXpbBuilder(&st, IXpbBuilder::DPB, nullptr, 0);
		dpb->insertString(&st, isc_dpb_user_name, "SYSDBA");
		dpb->insertString(&st, isc_dpb_password, "masterkey");
		dpb->insertString(&st, isc_dpb_lc_ctype, "UTF8");
		IAttachment* att = master->getDispatcher()->attachDatabase(&st, argv[1],
			dpb->getBufferLength(&st), dpb->getBuffer(&st));
		ITransaction* tra = att->startTransaction(&st, 0, nullptr);

		att->execute(&st, tra, 0, "recreate table t (v varchar(40) character set none, "
			"o char(4) character set octets, u varchar(10) character set utf8)", 3,
			nullptr, nullptr, nullptr, nullptr);
		tra->commitRetaining(&st);
		att->execute(&st, tra, 0, "insert into t values ('science-fiction', x'00FF80E9', 'abc')", 3,
			nullptr, nullptr, nullptr, nullptr);
		att->execute(&st, tra, 0, "recreate table n (v varchar(10) character set none)", 3,
			nullptr, nullptr, nullptr, nullptr);
		tra->commitRetaining(&st);

		// output side
		checkFetch(st, att, tra, "9222-none-varchar-15-of-40", "select v from t", "science-fiction");
		checkFetch(st, att, tra, "9222-octets-binary", "select o from t", std::string("\x00\xFF\x80\xE9", 4));
		checkFetch(st, att, tra, "9222-system-none-char",
			"select cast('PRIMARY KEY' as char(11) character set none) from rdb$database", "PRIMARY KEY");
		checkFetch(st, att, tra, "utf8-column-unchanged", "select u from t", "abc");

		// input side: a Latin-1 byte into a NONE column through a CS_dynamic parameter
		try
		{
			IStatement* ins = att->prepare(&st, tra, 0, "insert into n values (?)", 3,
				IStatement::PREPARE_PREFETCH_METADATA);
			IMessageMetadata* im = ins->getInputMetadata(&st);
			IMetadataBuilder* b = im->getBuilder(&st);
			b->setCharSet(&st, 0, 127);
			IMessageMetadata* dyn = b->getMetadata(&st);
			b->release();
			unsigned char msg[64] = {};
			unsigned char* p = msg + dyn->getOffset(&st, 0);
			*(unsigned short*) p = 4;
			memcpy(p + 2, "caf\xE9", 4);
			*(short*) (msg + dyn->getNullOffset(&st, 0)) = 0;
			ins->execute(&st, tra, dyn, msg, nullptr, nullptr);
			dyn->release();
			im->release();
			ins->free(&st);
			checkFetch(st, att, tra, "9222-input-latin1-into-none", "select v from n", "caf\xE9");
		}
		catch (const FbException& e)
		{
			report("9222-input-latin1-into-none", false, errText(e));
		}

		tra->commit(&st);
		att->detach(&st);
	}
	catch (const FbException& e)
	{
		report("setup", false, errText(e));
	}
	return failed ? 1 : 0;
}
