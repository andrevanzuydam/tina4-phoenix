-- Issue 5114: "Unexpected end of command" column points into a trailing comment.
-- Our log: isql answers first ("Expected end of statement"); the engine's position needs a driver prepare.
-- Expected now: part A (reporter's text, no terminator, EOF) -> isql's own "Expected end of statement, encountered EOF",
--   no engine message. Part B (asfernandes' form, ';' after comments and blank lines) reaches the engine; we only record
--   the line/column it gives (log line 249 says a driver prepare showed line 7, column 9).
-- Part B first, because part A ends the input.
-- Added after the first run: the reporter's exact text with ';' straight after the last comment (no blank lines).
SELECT
    T.*
FROM
    (SELECT
       '1'
    FROM
        RDB$DATABASE

-- Comment
-- Comment
-- Comment
-- Comment
;
SELECT
    T.*
FROM
    (SELECT
       '1'
    FROM
        RDB$DATABASE

-- Comment
-- Comment
-- Comment
-- Comment



;
SELECT
    T.*
FROM
    (SELECT
       '1'
    FROM
        RDB$DATABASE

-- Comment
-- Comment
-- Comment
-- Comment
