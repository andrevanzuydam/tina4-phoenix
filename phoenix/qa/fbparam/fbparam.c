/*
 * fbparam - run one SQL statement with parameters the way a typed client sends them.
 *
 *   fbparam <database> "<sql with ?>" [value ...]        ISC_USER / ISC_PASSWORD from the environment
 *
 * Prepares the statement, prints how the server DESCRIBES each parameter (type, length,
 * scale, charset), then sends every value in that described type - as the C API, Jaybird
 * and the .NET provider do. A text value longer than the described length is sent as is,
 * with the length set to the value's: that is what a client does when it trusts the server
 * for the type but not the length, and it's what reaches the engine's own length checks.
 * Python's firebird-driver instead sets each parameter's type from the Python value, which
 * can hide parameter-description bugs (Firebird #1361).
 *
 * FBPARAM_LENGTH=described makes it a strict client: a text value longer than the described
 * length is refused before sending ("would truncate"), as Jaybird and .NET raise a data
 * truncation error - that shows whether the server describes the parameter too short.
 * FBPARAM_CHARSET sets the connection charset (default UTF8).
 *
 * Values: a string, or NULL. Rows are printed one per line, columns separated by " | ".
 * Exit code 0 on success, 1 on any Firebird error (printed in full).
 */
#include <ibase.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static ISC_STATUS_ARRAY st;
static isc_db_handle db = 0;
static isc_tr_handle tr = 0;

/* Never leave with an attachment open: the client library crashes at exit if we do. */
static int finish(int rc)
{
	ISC_STATUS_ARRAY tmp;
	if (tr)
		isc_rollback_transaction(tmp, &tr);
	if (db)
		isc_detach_database(tmp, &db);
	fflush(stdout);
	return rc;
}

static int fail(const char* what)
{
	char buf[512];
	const ISC_STATUS* p = st;
	fprintf(stdout, "ERROR in %s\n", what);
	while (fb_interpret(buf, sizeof(buf), &p))
		fprintf(stdout, "  %s\n", buf);
	return finish(1);
}

static const char* tname(short t)
{
	switch (t & ~1)
	{
		case SQL_TEXT: return "CHAR";
		case SQL_VARYING: return "VARCHAR";
		case SQL_SHORT: return "SMALLINT";
		case SQL_LONG: return "INTEGER";
		case SQL_INT64: return "BIGINT";
		case SQL_FLOAT: return "FLOAT";
		case SQL_DOUBLE: return "DOUBLE";
		case SQL_TIMESTAMP: return "TIMESTAMP";
		case SQL_TYPE_DATE: return "DATE";
		case SQL_TYPE_TIME: return "TIME";
		case SQL_BLOB: return "BLOB";
		case SQL_BOOLEAN: return "BOOLEAN";
		default: return "other";
	}
}

static XSQLDA* alloc_da(short n)
{
	XSQLDA* da = (XSQLDA*) calloc(1, XSQLDA_LENGTH(n > 0 ? n : 1));
	da->version = SQLDA_VERSION1;
	da->sqln = n > 0 ? n : 1;
	return da;
}

/* Put a string value into an input XSQLVAR, keeping the described type. */
static int set_param(XSQLVAR* v, const char* s, int idx)
{
	static short nullind[256];
	v->sqlind = &nullind[idx];
	if (!strcmp(s, "NULL"))
	{
		nullind[idx] = -1;
		v->sqltype |= 1;
		v->sqldata = calloc(1, v->sqllen + 2);
		return 0;
	}
	nullind[idx] = 0;
	v->sqltype |= 1;	/* nullable so sqlind is honoured */
	const size_t len = strlen(s);
	switch (v->sqltype & ~1)
	{
		case SQL_VARYING:
		{
			if ((short) len > v->sqllen && getenv("FBPARAM_LENGTH") && !strcmp(getenv("FBPARAM_LENGTH"), "described"))
			{
				printf("param %d: value of %zu bytes would truncate to the described %d - a strict client refuses it\n",
					idx + 1, len, v->sqllen);
				return 3;
			}
			if ((short) len > v->sqllen)
				v->sqllen = (short) len;	/* the value's length, the described type */
			char* d = calloc(1, len + 2);
			*(short*) d = (short) len;
			memcpy(d + 2, s, len);
			v->sqldata = d;
			return 0;
		}
		case SQL_TEXT:
		{
			if ((short) len > v->sqllen)
				v->sqllen = (short) len;
			char* d = calloc(1, v->sqllen);
			memset(d, ' ', v->sqllen);
			memcpy(d, s, len);
			v->sqldata = d;
			return 0;
		}
		case SQL_SHORT: { short* d = malloc(sizeof(short)); *d = (short) atoi(s); v->sqldata = (char*) d; return 0; }
		case SQL_LONG: { ISC_LONG* d = malloc(sizeof(ISC_LONG)); *d = atol(s); v->sqldata = (char*) d; return 0; }
		case SQL_INT64: { ISC_INT64* d = malloc(sizeof(ISC_INT64)); *d = atoll(s); v->sqldata = (char*) d; return 0; }
		case SQL_DOUBLE: { double* d = malloc(sizeof(double)); *d = atof(s); v->sqldata = (char*) d; return 0; }
		case SQL_FLOAT: { float* d = malloc(sizeof(float)); *d = (float) atof(s); v->sqldata = (char*) d; return 0; }
		default:
			fprintf(stdout, "param %d: type %s not handled by fbparam - extend it\n", idx + 1, tname(v->sqltype));
			return 1;
	}
}

static void print_col(const XSQLVAR* v)
{
	if ((v->sqltype & 1) && *v->sqlind < 0) { fputs("NULL", stdout); return; }
	switch (v->sqltype & ~1)
	{
		case SQL_VARYING: printf("%.*s", *(short*) v->sqldata, v->sqldata + 2); break;
		case SQL_TEXT: printf("%.*s", v->sqllen, v->sqldata); break;
		case SQL_SHORT: printf("%d", *(short*) v->sqldata); break;
		case SQL_LONG: printf("%ld", (long) *(ISC_LONG*) v->sqldata); break;
		case SQL_INT64: printf("%lld", (long long) *(ISC_INT64*) v->sqldata); break;
		case SQL_DOUBLE: printf("%.17g", *(double*) v->sqldata); break;
		case SQL_FLOAT: printf("%.9g", *(float*) v->sqldata); break;
		case SQL_BOOLEAN: printf("%s", *(unsigned char*) v->sqldata ? "TRUE" : "FALSE"); break;
		default: printf("<%s>", tname(v->sqltype));
	}
}

int main(int argc, char** argv)
{
	if (argc < 3)
	{
		fprintf(stderr, "usage: fbparam <database> \"<sql>\" [value ...]\n");
		return 2;
	}
	isc_stmt_handle stmt = 0;
	const char* user = getenv("ISC_USER") ? getenv("ISC_USER") : "SYSDBA";
	const char* pass = getenv("ISC_PASSWORD") ? getenv("ISC_PASSWORD") : "masterkey";
	char dpb[256];
	char* p = dpb;
	*p++ = isc_dpb_version1;
	*p++ = isc_dpb_user_name; *p++ = (char) strlen(user); memcpy(p, user, strlen(user)); p += strlen(user);
	*p++ = isc_dpb_password; *p++ = (char) strlen(pass); memcpy(p, pass, strlen(pass)); p += strlen(pass);
	const char* cs = getenv("FBPARAM_CHARSET") ? getenv("FBPARAM_CHARSET") : "UTF8";
	*p++ = isc_dpb_lc_ctype; *p++ = (char) strlen(cs); memcpy(p, cs, strlen(cs)); p += strlen(cs);

	if (isc_attach_database(st, 0, argv[1], &db, (short) (p - dpb), dpb)) return fail("attach");
	if (isc_start_transaction(st, &tr, 1, &db, 0, NULL)) return fail("start transaction");
	if (isc_dsql_allocate_statement(st, &db, &stmt)) return fail("allocate");

	XSQLDA* out = alloc_da(20);
	if (isc_dsql_prepare(st, &tr, &stmt, 0, argv[2], 3, out)) return fail("prepare");
	XSQLDA* in = alloc_da(20);
	if (isc_dsql_describe_bind(st, &stmt, 1, in)) return fail("describe_bind");

	const int nvals = argc - 3;
	for (int i = 0; i < in->sqld; ++i)
	{
		XSQLVAR* v = &in->sqlvar[i];
		printf("param %d described as %s(%d) scale %d subtype/charset %d\n", i + 1, tname(v->sqltype),
			(v->sqltype & ~1) == SQL_VARYING || (v->sqltype & ~1) == SQL_TEXT ? v->sqllen : 0, v->sqlscale, v->sqlsubtype);
	}
	if (nvals != in->sqld)
	{
		printf("statement has %d parameter(s), %d value(s) given\n", in->sqld, nvals);
		return finish(2);
	}
	for (int i = 0; i < in->sqld; ++i)
		{ const int rc = set_param(&in->sqlvar[i], argv[3 + i], i); if (rc) return finish(rc); }

	if (out->sqld > out->sqln)
	{
		const short n = out->sqld;
		free(out);
		out = alloc_da(n);
		if (isc_dsql_describe(st, &stmt, 1, out)) return fail("describe");
	}
	static short ind[256];
	for (int i = 0; i < out->sqld; ++i)
	{
		XSQLVAR* v = &out->sqlvar[i];
		v->sqldata = calloc(1, v->sqllen + 2);
		v->sqlind = &ind[i];
	}

	if (out->sqld == 0)
	{
		if (isc_dsql_execute(st, &tr, &stmt, 1, in)) return fail("execute");
		printf("executed\n");
	}
	else
	{
		if (isc_dsql_execute(st, &tr, &stmt, 1, in)) return fail("execute");
		ISC_STATUS r;
		int rows = 0;
		while ((r = isc_dsql_fetch(st, &stmt, 1, out)) == 0)
		{
			for (int i = 0; i < out->sqld; ++i)
			{
				if (i) fputs(" | ", stdout);
				print_col(&out->sqlvar[i]);
			}
			putchar('\n');
			++rows;
		}
		if (r != 100) return fail("fetch");
		printf("%d row(s)\n", rows);
	}
	if (isc_commit_transaction(st, &tr)) return fail("commit");
	return finish(0);
}
