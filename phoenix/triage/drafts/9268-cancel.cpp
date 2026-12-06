#include <firebird/Interface.h>
#include <chrono>
#include <cstdio>
#include <cstring>
#include <thread>
using namespace Firebird;
static IMaster* master = fb_get_master_interface();
int main(int argc, char** argv)
{
	const char mode = argv[2][0]; const bool distinct = mode == '1';
	ThrowStatusWrapper st(master->getStatus());
	IUtil* utl = master->getUtilInterface();
	IXpbBuilder* dpb = utl->getXpbBuilder(&st, IXpbBuilder::DPB, nullptr, 0);
	dpb->insertString(&st, isc_dpb_user_name, "SYSDBA");
	dpb->insertString(&st, isc_dpb_password, "masterkey");
	IAttachment* att = master->getDispatcher()->attachDatabase(&st, argv[1], dpb->getBufferLength(&st), dpb->getBuffer(&st));
	ITransaction* tra = att->startTransaction(&st, 0, nullptr);
	char sql[512];
	if (mode == '2')
		snprintf(sql, sizeof sql, "select first 1 a.rdb$type + b.rdb$type * 1000 + c.rdb$type * 1000000 x "
			"from rdb$types a, rdb$types b, (select rdb$type from rdb$types rows 300) c order by 1 desc");
	else
		snprintf(sql, sizeof sql, "select count(*) from (select %s a.rdb$type + b.rdb$type * 1000 + c.rdb$type * 1000000 x "
			"from rdb$types a, rdb$types b, (select rdb$type from rdb$types rows 300) c)", distinct ? "distinct" : "");
	auto t0 = std::chrono::steady_clock::now();
	std::chrono::steady_clock::time_point tc;
	std::thread canceller([&] {
		std::this_thread::sleep_for(std::chrono::seconds(2));
		tc = std::chrono::steady_clock::now();
		ThrowStatusWrapper st2(master->getStatus());
		try { att->cancelOperation(&st2, fb_cancel_raise); } catch (const FbException&) { printf("cancel call failed\n"); }
		printf("cancelOperation returned after %.1fs\n", std::chrono::duration<double>(std::chrono::steady_clock::now() - tc).count());
	});
	const char* res = "completed";
	char msg[256] = "";
	try
	{
		IResultSet* rs = att->openCursor(&st, tra, 0, sql, 3, nullptr, nullptr, nullptr, nullptr, 0);
		unsigned char buf[64];
		rs->fetchNext(&st, buf);
		rs->close(&st);
	}
	catch (const FbException& e) { res = "error"; utl->formatStatus(msg, sizeof msg, e.getStatus()); }
	auto t1 = std::chrono::steady_clock::now();
	canceller.join();
	printf("mode=%c %s after %.1fs total, %.1fs after cancel | %s\n", mode, res,
		std::chrono::duration<double>(t1 - t0).count(), std::chrono::duration<double>(t1 - tc).count(), strtok(msg, "\n") ? msg : "");
	return 0;
}
