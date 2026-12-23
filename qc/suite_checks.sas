/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : suite_checks.sas
 Purpose   : Verify study anchors, consolidate checks and export QC results
**************************************************************************/
/* Fixed anchors come from the accepted CDISCPILOT01 profile.
   Independent queries below use ADaM, not the production selections. */
%macro suite_checks;
    %local bad;
    proc sql;
        create table qc.SuiteChecks
            (report char(8), test char(80), observed num, expected num);
        insert into qc.SuiteChecks
            select 'STUDY','ADSL subjects',count(*),306 from adam.adsl;
        insert into qc.SuiteChecks
            select 'STUDY','Safety subjects',sum(SAFFL='Y'),254 from adam.adsl;
        insert into qc.SuiteChecks
            select 'STUDY','Placebo actual N',sum(SAFFL='Y' and TRT01A='Placebo'),86 from adam.adsl;
        insert into qc.SuiteChecks
            select 'STUDY','High dose actual N',sum(SAFFL='Y' and TRT01A='Xanomeline High Dose'),72 from adam.adsl;
        insert into qc.SuiteChecks
            select 'STUDY','Low dose actual N',sum(SAFFL='Y' and TRT01A='Xanomeline Low Dose'),96 from adam.adsl;
        insert into qc.SuiteChecks
            select 'STUDY','Treatment denominator mismatches',count(*),0
            from qc.Denominators as d left join
              (select TRT01A,count(*) as n from adam.adsl where SAFFL='Y' group by TRT01A) as a
              on d._TRTLBL=a.TRT01A
            where (d.COLID<&_NCOL and d.DENOM ne a.n) or (d.COLID=&_NCOL and d.DENOM ne 254);
    quit;
    %guard(Study QC);
    %if &Only=ALL or %sysfunc(indexw(&Only,T001)) %then %do;
        proc sql;
            insert into qc.SuiteChecks
                select 'T001','Age N and mean mismatches',count(*),0
                from qc.T001age as t inner join qc.Denominators as d on t.COLID=d.COLID
                left join (select TRT01A,count(AGE) as n,avg(AGE) as avg_age
                           from adam.adsl where SAFFL='Y' group by TRT01A) as a on d._TRTLBL=a.TRT01A
                where t.COLID<&_NCOL and (t.n ne a.n or missing(t.mean) or abs(t.mean-a.avg_age)>1e-8);
            insert into qc.SuiteChecks
                select 'T001','Total nonmissing ages',sum(N),254 from qc.T001age where COLID=&_NCOL;
            %qc_categories(sex);
            %qc_categories(race);
            %qc_categories(ethnic);
        quit;
        %guard(T001 QC);
    %end;
    %if &Only=ALL or %sysfunc(indexw(&Only,T003)) %then %do;
        proc sql;
            insert into qc.SuiteChecks
                select 'T003','Baseline records for four parameters',count(*),1016 from qc.T003selection;
            insert into qc.SuiteChecks
                select 'T003','Baseline N or mean mismatches',count(*),0
                from (select v.PARAM, count(v.AVAL) as n, avg(v.AVAL) as avg_val
                      from adam.advs as v inner join adam.adsl as a
                      on v.STUDYID=a.STUDYID and v.USUBJID=a.USUBJID
                      where a.SAFFL='Y' and v.ABLFL='Y' and v.PARAMCD in ('HEIGHT','WEIGHT','BMI','BSA')
                      group by v.PARAM) as raw
                full join (select * from qc.T003stats where COLID=&_NCOL) as t
                  on raw.PARAM=t.GROUPLABEL
                where t.n ne raw.n or missing(t.mean) or abs(t.mean-raw.avg_val)>1e-8;
        quit;
        %guard(T003 QC);
    %end;
    %if &Only=ALL or %sysfunc(indexw(&Only,T076)) or %sysfunc(indexw(&Only,T094)) %then %do;
        proc sql;
            create table _tlf_checkae as
            select a.USUBJID,a.AESEQ,a.AEBODSYS,a.AEDECOD,a.AESER,a.AESEV,a.AEOUT,p.TRT01A
            from adam.adae as a inner join adam.adsl as p
              on a.STUDYID=p.STUDYID and a.USUBJID=p.USUBJID
            where p.SAFFL='Y' and a.TRTEMFL='Y';
            insert into qc.SuiteChecks
                select 'TEAE','Distinct subjects',count(distinct USUBJID),217 from _tlf_checkae;
            insert into qc.SuiteChecks
                select 'TEAE','Events',count(*),1122 from _tlf_checkae;
            %if &Only=ALL or %sysfunc(indexw(&Only,T076)) %then %do;
                insert into qc.SuiteChecks
                    select 'T076','Any TEAE total',sum(N),217 from qc.T076counts
                    where SOCN=0 and COLID=&_NCOL;
                create table _tlf_expectedpt as
                select AEBODSYS, AEDECOD, count(distinct USUBJID) as n
                from _tlf_checkae group by AEBODSYS, AEDECOD;
                create table _tlf_displaypt as
                select s.TXTVar as soc, strip(p.TXTVar) as pt, p.N
                from qc.T076counts as p inner join qc.T076counts as s
                  on p.SOCN=s.SOCN and p.COLID=s.COLID and s.ROWNUM=0
                where p.SOCN>0 and p.ROWNUM>0 and p.COLID=&_NCOL;
                insert into qc.SuiteChecks
                    select 'T076','SOC/PT pooled subject count mismatches',count(*),0
                    from _tlf_expectedpt as a full join _tlf_displaypt as d
                    on a.AEBODSYS=d.soc and a.AEDECOD=d.pt where a.n ne d.n;
            %end;
            %if &Only=ALL or %sysfunc(indexw(&Only,T094)) %then %do;
                insert into qc.SuiteChecks
                    select 'T094','Any TEAE subjects',sum(N),217 from qc.T094counts
                    where ROWNUM=1 and COLID=&_NCOL;
                insert into qc.SuiteChecks
                    select 'T094','Any TEAE events',sum(m),1122 from qc.T094events
                    where ROWNUM=1 and COLID=&_NCOL;
                insert into qc.SuiteChecks
                    select 'T094','Rows with fewer events than subjects',count(*),0
                    from qc.T094events as e full join qc.T094counts as c
                    on e.ROWNUM=c.ROWNUM and e.COLID=c.COLID
                    where missing(e.m) or missing(c.N) or e.m<c.N;
                insert into qc.SuiteChecks
                    select 'T094','Group event or subject total mismatches',count(*),0
                    from (select TRT01A,count(*) as m,count(distinct USUBJID) as n
                          from _tlf_checkae group by TRT01A) as raw
                    inner join qc.Denominators as d on raw.TRT01A=d._TRTLBL
                    left join qc.T094events as e on e.COLID=d.COLID and e.ROWNUM=1
                    left join qc.T094counts as c on c.COLID=d.COLID and c.ROWNUM=1
                    where raw.m ne e.m or raw.n ne c.n;
                insert into qc.SuiteChecks
                    select 'T094','Columns failing event partitions',count(*),0 from
                    (select COLID,sum(case when ROWNUM=1 then m else 0 end) as total,
                            sum(case when ROWNUM between 2 and 4 then m else 0 end) as serious,
                            sum(case when ROWNUM between 5 and 8 then m else 0 end) as severity,
                            sum(case when ROWNUM between 9 and 12 then m else 0 end) as outcome
                     from qc.T094events group by COLID) as x
                    where total ne serious or total ne severity or total ne outcome;
            %end;
        quit;
        %guard(TEAE QC);
    %end;
    %if &Only=ALL or %sysfunc(indexw(&Only,L011)) %then %do;
        %qc_listing(L011,1191);
        proc sql;
            insert into qc.SuiteChecks
                select 'L011','Printed TEAE flags',sum(scan(C8,2,' /')='Y'),1122 from qc.L011print;
            insert into qc.SuiteChecks
                select 'L011','Unmatched event keys',count(*),0 from adam.adae as a
                full join qc.L011print as l on a.USUBJID=l.C2 and a.AESEQ=input(l.C3,best32.)
                where missing(a.USUBJID) or missing(l.C2);
        quit;
        %guard(L011 QC);
    %end;
    %if &Only=ALL or %sysfunc(indexw(&Only,L033)) %then %do;
        %qc_listing(L033,306);
        proc sql;
            insert into qc.SuiteChecks
                select 'L033','Printed safety flags',sum(C9='Y'),254 from qc.L033print;
            insert into qc.SuiteChecks
                select 'L033','Assignment mismatches',count(*),0 from adam.adsl as a
                full join qc.L033print as l on a.USUBJID=l.C2
                where missing(a.USUBJID) or missing(l.C2) or a.TRT01A ne l.C1 or a.TRT01P ne l.C3;
        quit;
        %guard(L033 QC);
    %end;
    %adsl_checks;
    proc append base=qc.SuiteChecks data=_tlf_report_checks; run;
    %guard(Combining report checks);
    proc sql noprint;
        select count(*) into :bad trimmed from qc.RunStatus as s
        where not (s.ID='T121' and s.STATUS='BLOCKED' and &pending121=1)
          and not exists (select * from qc.SuiteChecks as c where c.report=s.ID);
    quit;
    %guard(Checking report QC coverage);
    %if &bad ne 0 %then %do; %fatal(&bad reports have no QC results.); %end;
    data qc.SuiteChecks;
        set qc.SuiteChecks;
        length status $4;
        if not missing(observed) and observed=expected then status='PASS';
        else do;
            status='FAIL';
            putlog 'WARNING: [Dummy183] QC discrepancy: ' report= test= observed= expected=;
        end;
    run;
    data _null_;
        set qc.SuiteChecks;
        file "&RunDir.&D183Sep.Checks.csv" dsd dlm=',' lrecl=2048;
        if _n_=1 then put 'Report,Check,Observed,Expected,Status';
        put report test observed expected status;
    run;
    proc sql noprint;
        select count(*) into :bad trimmed from qc.SuiteChecks where status ne 'PASS';
    quit;
    %guard(Writing QC results);
    %if &bad>0 %then %do;
        %fatal(&bad checks failed. Inspect &RunDir.&D183Sep.Checks.csv);
    %end;
%mend;

%macro qc_categories(var);
    insert into qc.SuiteChecks
        select 'T001',"&var categories not summing to N",count(*),0 from
        (select COLID,sum(n) as actual,max(denom) as expected
         from qc.T001&var where SHOWSTAT=1 group by COLID) as x
        where actual ne expected;
%mend;

%macro qc_listing(id,expected);
    proc sql;
        insert into qc.SuiteChecks
            select "&id",'Printable records',count(*),&expected from qc.&id.print;
        insert into qc.SuiteChecks
            select "&id",'Distinct detail rows in PROC REPORT',count(distinct ROWNUM),&expected
            from qc.&id.report where missing(_BREAK_);
    quit;
    %guard(&id row count QC);
%mend;
