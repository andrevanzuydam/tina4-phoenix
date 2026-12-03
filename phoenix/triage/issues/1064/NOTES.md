# #1064 DROP TABLE CASCADE - notes

Not shipped on 6.0.0.2535: `drop table dev.master cascade` is a syntax error (`Token unknown - cascade`).

`DROP SCHEMA dev CASCADE`, new in 6.0, removed the master table, its detail table, a view and a trigger in one go - 0 objects left. That covers the 2002 use case ("nuke part of a development database") when the objects live in their own schema.

No comment upstream under the triage rules. Whether to mention `DROP SCHEMA ... CASCADE` to the requester is a call for Andre.
