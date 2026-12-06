// Seek-then-read check for #9101, built by test.py against the engine under test.
// usage: seekread <database> <case>   case: issue | sweep-stream | sweep-segmented | sweep-many
// Prints one line per check: "ok <name>" or "FAIL <name>: <detail>".
#include <firebird/Interface.h>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

using namespace Firebird;

static IMaster* master = fb_get_master_interface();

static std::string readRest(ThrowStatusWrapper& st, IBlob* blob, unsigned bufLen)
{
	std::string out;
	std::vector<char> buf(bufLen);
	for (;;)
	{
		unsigned got = 0;
		const int rc = blob->getSegment(&st, bufLen, buf.data(), &got);
		if (rc == IStatus::RESULT_NO_DATA)
			break;
		out.append(buf.data(), got);
		if (out.size() > 100000)
			break;
	}
	return out;
}

int main(int argc, char** argv)
{
	const char* database = argv[1];
	const std::string what = argv[2];
	ThrowStatusWrapper st(master->getStatus());
	IUtil* utl = master->getUtilInterface();
	int failed = 0;
	try
	{
		IXpbBuilder* dpb = utl->getXpbBuilder(&st, IXpbBuilder::DPB, nullptr, 0);
		dpb->insertString(&st, isc_dpb_user_name, "SYSDBA");
		dpb->insertString(&st, isc_dpb_password, "masterkey");
		IAttachment* att = master->getDispatcher()->attachDatabase(&st, database,
			dpb->getBufferLength(&st), dpb->getBuffer(&st));
		ITransaction* tra = att->startTransaction(&st, 0, nullptr);

		// the pieces each blob is written in
		std::vector<std::string> parts;
		bool stream = what != "sweep-segmented";
		if (what == "sweep-many")
			for (int i = 0; i < 60; ++i)
				parts.push_back(std::string(1 + (i * 37) % 150, char('a' + i % 26)));
		else
			parts = { "first segment", "second, longer segment", "third" };
		std::string all;
		for (auto& s : parts)
			all += s;

		const unsigned char streamBpb[] = { isc_bpb_version1, isc_bpb_type, 1, isc_bpb_type_stream };
		ISC_QUAD id{};
		IBlob* blob = att->createBlob(&st, tra, &id, stream ? sizeof streamBpb : 0, stream ? streamBpb : nullptr);
		for (auto& s : parts)
			blob->putSegment(&st, (unsigned) s.size(), s.data());
		blob->close(&st);

		// materialize it, commit, then fetch the id back (a remote fetch gets it inline)
		att->execute(&st, tra, 0, "recreate table docs (id int, data blob)", 3, nullptr, nullptr, nullptr, nullptr);
		tra->commitRetaining(&st);
		IStatement* ins = att->prepare(&st, tra, 0, "insert into docs (id, data) values (1, ?)", 3,
			IStatement::PREPARE_PREFETCH_METADATA);
		IMessageMetadata* im = ins->getInputMetadata(&st);
		unsigned char inMsg[32];
		memcpy(inMsg + im->getOffset(&st, 0), &id, sizeof id);
		*(short*) (inMsg + im->getNullOffset(&st, 0)) = 0;
		ins->execute(&st, tra, im, inMsg, nullptr, nullptr);
		tra->commitRetaining(&st);

		const unsigned offsets = what == "issue" ? 1 : (unsigned) all.size() + 1;
		for (unsigned i = 0; i < offsets; ++i)
		{
			const unsigned off = what == "issue" ? 35 : i;
			IStatement* sel = att->prepare(&st, tra, 0, "select data from docs where id = 1", 3,
				IStatement::PREPARE_PREFETCH_METADATA);
			IMessageMetadata* om = sel->getOutputMetadata(&st);
			unsigned char outMsg[32];
			IResultSet* curs = sel->openCursor(&st, tra, nullptr, nullptr, om, 0);
			curs->fetchNext(&st, outMsg);
			ISC_QUAD selId;
			memcpy(&selId, outMsg + om->getOffset(&st, 0), sizeof selId);
			curs->close(&st);

			blob = att->openBlob(&st, tra, &selId, 0, nullptr);
			char name[64];
			snprintf(name, sizeof name, "%s-seek-%u", what.c_str(), off);
			try
			{
				blob->seek(&st, 0, (int) off);
				if (!stream)
				{
					printf("FAIL %s: seek on a segmented blob was allowed\n", name);
					++failed;
				}
				else
				{
					const std::string got = readRest(st, blob, 63);
					const std::string want = all.substr(off);
					if (got == want)
						printf("ok %s\n", name);
					else
					{
						printf("FAIL %s: read %zu bytes, want %zu\n", name, got.size(), want.size());
						++failed;
					}
				}
			}
			catch (const FbException& e)
			{
				char msg[256];
				utl->formatStatus(msg, sizeof msg, e.getStatus());
				const bool expected = !stream && strstr(msg, "invalid BLOB type");
				printf("%s %s: %s\n", expected ? "ok" : "FAIL", name, expected ? "segmented blob refuses seek" : msg);
				failed += !expected;
				if (!stream)
					i = offsets;	// one check is enough
			}
			blob->close(&st);
			sel->free(&st);
		}
		tra->commit(&st);
		att->detach(&st);
	}
	catch (const FbException& e)
	{
		char msg[256];
		utl->formatStatus(msg, sizeof msg, e.getStatus());
		printf("FAIL setup: %s\n", msg);
		return 1;
	}
	return failed ? 1 : 0;
}
