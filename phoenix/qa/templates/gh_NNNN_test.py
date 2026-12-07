#coding:utf-8

"""
ID:          issue-NNNN
ISSUE:       https://github.com/FirebirdSQL/firebird/issues/NNNN
TITLE:       <the issue's title>
DESCRIPTION:
    <What the test does, in two or three sentences: the setup, the statement that showed the bug,
    and what must come out now.>
NOTES:
    <Preconditions the test checks (config, data size, server mode).>
    Confirmed bug on <version>-<short hash>: <what it did>.
    Checked on <version>-<short hash> with the fix.
"""

import pytest
from firebird.qa import *

# A fresh database per test; set what the report needs (charset, page size, dialect).
db = db_factory(charset = 'WIN1252')

# isql is the default. For a parameter's description use sqlda_display + planonly;
# for parameters as the engine handles them use execute statement / execute block in PSQL.
test_script = """
    set list on;
    create table t (field1 varchar(10));
    commit;

    set sqlda_display on;
    set planonly on;
    select count(*) from t where field1 like ?;
"""

# Normalise what may differ between runs or versions; keep only the lines that matter.
act = isql_act('db', test_script, substitutions = [('^((?!(SQLSTATE|sqltype|INPUT|OUTPUT)).)*$', ''), ('[ \t]+', ' ')])

expected_stdout = """
    INPUT message field count: 1
    01: sqltype: 448 VARYING Nullable scale: 0 subtype: 0 len: <expected length> charset: 53 WIN1252
"""

@pytest.mark.version('>=3.0')
def test_1(act: Action):
    act.expected_stdout = expected_stdout
    act.execute(combine_output = True)
    assert act.clean_stdout == act.clean_expected_stdout
