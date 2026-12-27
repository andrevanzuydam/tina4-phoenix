-- Issue 6685: this SIMILAR TO loops forever (100% CPU).
-- Our log: Fixed - the report's query returns at once (re2 since 4.0; QA test exists).
-- Expected now: the query returns one RDB$DATABASE row in well under a second (stats elapsed time shown).
create database '/tmp/triage-6685.fdb' user sysdba;
set list on;
set stats on;
select
  count(*) as matched
from
  RDB$DATABASE
where
  '<licenc>
        <items>
            <item title="CallCenter" value="false"/>
            <item title="CRM" value="false"/>
            <item title="Securities" value="false"/>
            <item title="Credits" value="false"/>
            <item title="Registry" value="true"/>
            <item title="Campaign" value="true"/>
            <item title="Damages" value="false"/>
            <item title="Prints" value="false"/>
            <item title="Online" value="true"/>
         </items>
   </licenc>' similar to '%title="_{3,40}" value="true"%';
