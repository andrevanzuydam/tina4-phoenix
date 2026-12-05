create database '/tmp/triage-1625.fdb' user sysdba;
CREATE TABLE registracnikategorie (RegistracniKategorieID integer NOT NULL PRIMARY KEY, Nazev VARCHAR(32) NOT NULL, Rok NUMERIC(4) default 0, JednotkaID NUMERIC(18) NOT NULL, Typ INTEGER default 0);
CREATE TABLE clenstvi (ClenstviID integer NOT NULL PRIMARY KEY, JednotkaID NUMERIC(18) NOT NULL, OsobaID integer NOT NULL, Typ integer NOT NULL, Vznik DATE, Zanik DATE);
commit;
insert into registracnikategorie values (1,'a',2020,5,1);
insert into registracnikategorie values (2,'b',2020,5,2);
insert into clenstvi values (1,5,7,2,null,null);
select Nazev, RegistracniKategorieId FROM RegistracniKategorie
WHERE JednotkaID = 5 AND Rok=2020 AND Typ <= (CASE (SELECT MAX(Typ) FROM Clenstvi WHERE OsobaID = 7 AND JednotkaID = 5)
WHEN 2 THEN IIF(EXISTS(SELECT RegistracniKategorieID FROM registracniKategorie WHERE JednotkaId = 5 AND Rok = 2020 AND Typ=1),2,3)
WHEN 3 THEN 3 ELSE 1 END);
