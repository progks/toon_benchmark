/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : adsl_checks.sas
 Purpose   : Verify subject populations, categories and milestone selections
**************************************************************************/
/* Re-select subjects from ADSL, not the report populations. */
%macro adsl_checks;
    %qc_subject_table(T002,254,filter=RANDDT is not missing,arm=TRT01P);
    %qc_subject_table(T005,52,filter=ARM='Screen Failure');
    %qc_subject_table(T006,306);
    %qc_subject_table(T007,306);
    %qc_subject_table(T008,254,filter=RANDDT is not missing,arm=TRT01A);
    %qc_subject_table(T009,254,filter=RANDDT is not missing,arm=TRT01P);
    %qc_subject_table(T010,254,filter=TRTSDT is not missing,arm=TRT01A);
    %qc_subject_table(T011,306,arm=TRT01P);
    %qc_subject_table(T012,254,filter=SAFFL='Y',arm=TRT01A);
    %qc_subject_table(T013,306);
    %qc_subject_table(T014,254,filter=SAFFL='Y',arm=TRT01A);
    %qc_subject_table(T015,254,filter=SAFFL='Y',arm=TRT01A);
    %qc_subject_table(T016,254,filter=RANDDT is not missing,arm=TRT01P);
    %qc_subject_table(T017,254,filter=SAFFL='Y',arm=TRT01A);
    %qc_subject_table(T019,306);
    %qc_subject_listing(L016,filter=DTHFL='Y',anchor=3);
    %qc_subject_listing(L027,filter=SAFFL='N',anchor=52);
    %qc_subject_listing(L028,anchor=306);
    %qc_subject_listing(L035,filter=SAFFL='Y' and cmiss(TRT01P,TRT01A)=0 and TRT01A ne TRT01P);
    %qc_subject_listing(L037,filter=SAFFL='Y',anchor=254);
    %qc_subject_listing(L038,filter=EOSSTT='DISCONTINUED',anchor=144);
    %qc_subject_listing(L045,anchor=306);
    %qc_subject_listing(L052,filter=RANDDT is not missing,anchor=254);
    %qc_subject_listing(L053,filter=TRTSDT is not missing,anchor=254);
    %qc_subject_listing(L054,filter=ARM='Screen Failure',anchor=52);
%mend;

%macro qc_subject_table(id,anchor,filter=1=1,arm=);
    %local groups nprint;
    %if &Only ne ALL and %sysfunc(indexw(&Only,&id))=0 %then %return;
    proc sql noprint;
        create table _tlf_qraw as
        select a.*,
        %if %length(&arm) %then %do;
            coalescec(a.&arm,'[Missing]') as qarm length=100
        %end;
        %else %do;
            'Total' as qarm length=100
        %end;
        from adam.adsl as a where &filter;
        select count(distinct qarm) into :groups trimmed from _tlf_qraw;
        %if %length(&arm) %then %let groups=%eval(&groups+1);
        insert into qc.SuiteChecks
            select "&id",'Population size',count(*),&anchor from qc.&id.pop;
        insert into qc.SuiteChecks
            select "&id",'Subject or assignment mismatches',count(*),0
            from _tlf_qraw as a full join qc.&id.pop as p on a.USUBJID=p.USUBJID
            left join qc.&id.den as d on p._TRTID=d.COLID
            where missing(a.USUBJID) or missing(p.USUBJID) or d._TRTLBL ne a.qarm;
        insert into qc.SuiteChecks
            select "&id",'Column count',count(*),&groups from qc.&id.den;
        insert into qc.SuiteChecks
            select "&id",'Column denominator mismatches',count(*),0
            from qc.&id.den as d where d.DENOM ne
                (select count(*) from _tlf_qraw as a where d._TRTLBL='Total' or a.qarm=d._TRTLBL);
        select count(*) into :nprint trimmed from qc.&id.print;
        insert into qc.SuiteChecks
            select "&id",'Detail row count in PROC REPORT',count(*),&nprint
            from qc.&id.report where missing(_BREAK_) and not missing(TXTVar);
    quit;
    %guard(&id population QC);
    %if &id=T002 or &id=T005 %then %do;
        proc sql;
            insert into qc.SuiteChecks
                select "&id",'Age count and mean mismatches',count(*),0 from
                (select d.COLID,count(a.AGE) as n,avg(a.AGE) as mean
                 from qc.&id.den as d inner join _tlf_qraw as a
                 on d._TRTLBL='Total' or d._TRTLBL=a.qarm group by d.COLID) as q
                full join qc.&id.age as t on q.COLID=t.COLID
                where q.n ne t.n or missing(t.mean) or abs(t.mean-q.mean)>1e-8;
            %qc_adsl_category(sex);
            %qc_adsl_category(race);
            %qc_adsl_category(ethnic);
        quit;
    %end;
    %else %if &id=T019 %then %do;
        proc sql;
            insert into qc.SuiteChecks
                select 'T019','Recorded date counts and site count',count(*),1
                from qc.T019summary as s
                where s.subjects=306 and s.sites=(select count(distinct SITEID) from adam.adsl)
                  and s.nr=254 and s.nt=254 and s.neos=254
                  and s.r1=(select min(RANDDT) from adam.adsl) and s.r2=(select max(RANDDT) from adam.adsl)
                  and s.t1=(select min(TRTSDT) from adam.adsl) and s.t2=(select max(TRTSDT) from adam.adsl)
                  and s.e1=(select min(EOSDT) from adam.adsl) and s.e2=(select max(EOSDT) from adam.adsl);
        quit;
    %end;
    %else %do;
        %qc_adsl_counts;
    %end;
    %guard(&id result QC);
%mend;

%macro qc_adsl_category(var);
    insert into qc.SuiteChecks
        select "&id","&var category count mismatches",count(*),0
        from qc.&id.&var as t where t.SHOWSTAT=1 and t.N ne
        (select count(*) from _tlf_qraw as a
         where (t._TRTLBL='Total' or a.qarm=t._TRTLBL)
         and coalescec(a.&var,'[Missing]')=strip(t.TXTVar));
    insert into qc.SuiteChecks
        select "&id","&var complete columns",count(*),&groups from
        (select COLID from qc.&id.&var where SHOWSTAT=1 group by COLID
         having sum(N)=max(DENOM)) as x;
%mend;

%macro qc_adsl_counts;
    %local expected;
    proc sql noprint;
        %if &id=T006 %then %do;
            select count(distinct REGION1)+count(distinct catx(':',REGION1,SITEID))
            into :expected trimmed from _tlf_qraw;
        %end;
        %else %if &id=T008 %then %do;
            select count(distinct coalescec(TRT01P,'[Missing]')) into :expected trimmed from _tlf_qraw;
        %end;
        %else %if &id=T009 or &id=T010 %then %do;
            select count(distinct coalescec(SITEID,'[Missing]')) into :expected trimmed from _tlf_qraw;
        %end;
        %else %if &id=T013 %then %do;
            select 3+count(distinct coalescec(ARM,'[Missing]')) into :expected trimmed
            from _tlf_qraw where SAFFL='N';
        %end;
        %else %if &id=T014 %then %do;
            select 3*count(distinct coalescec(EOSSTT,'[Missing]')) into :expected trimmed from _tlf_qraw;
        %end;
        %else %if &id=T016 %then %do;
            select 5*count(distinct coalescec(AGEGR1,'[Missing]')) into :expected trimmed from _tlf_qraw;
        %end;
        %else %if &id=T007 %then %let expected=5;
        %else %if &id=T012 or &id=T015 %then %let expected=4;
        %else %let expected=3;
        create table _tlf_qcells as
        select t.*,d._TRTLBL as qcolumn from qc.&id.counts as t
        inner join qc.&id.den as d on t.COLID=d.COLID
        %if &id=T008 or &id=T009 or &id=T010 %then %do;
            where t.SHOWSTAT=1
        %end;
        ;
        insert into qc.SuiteChecks
            select "&id",'Number of count cells',count(*),%eval(&expected*&groups) from _tlf_qcells;
        insert into qc.SuiteChecks
            select "&id",'Row denominator mismatches',count(*),0 from _tlf_qcells as t
            where t.DENOM ne (select count(*) from _tlf_qraw as a where %qc_stratum);
        insert into qc.SuiteChecks
            select "&id",'Subject count mismatches',count(*),0 from _tlf_qcells as t
            where t.N ne (select count(distinct a.USUBJID) from _tlf_qraw as a
                          where %qc_stratum and (%qc_membership));
    quit;
%mend;

%macro qc_stratum;
    (t.qcolumn='Total' or t.qcolumn=a.qarm)
    %if &id=T006 %then %do;
        and t.REGION1=a.REGION1 and (t.detail=0 or t.SITEID=a.SITEID)
    %end;
    %else %if &id=T013 %then %do;
        and (t.ROWNUM=0 or a.SAFFL='N')
    %end;
    %else %if &id=T014 %then %do;
        and t.stratum=coalescec(a.EOSSTT,'[Missing]')
    %end;
    %else %if &id=T016 %then %do;
        and t.stratum=coalescec(a.AGEGR1,'[Missing]')
    %end;
%mend;

%macro qc_membership;
    %if &id=T006 %then %do;
        a.ARM='Screen Failure'
    %end;
    %else %if &id=T007 %then %do;
        (t.ROWNUM=1 and a.ARM='Screen Failure') or (t.ROWNUM=2 and a.RANDDT is not missing)
        or (t.ROWNUM=3 and a.TRTSDT is not missing)
        or (t.ROWNUM=4 and a.RANDDT is not missing and a.TRTSDT is missing)
        or (t.ROWNUM=5 and a.RANDDT is missing and a.TRTSDT is not missing)
    %end;
    %else %if &id=T008 %then %do;
        strip(t.TXTVar)=coalescec(a.TRT01P,'[Missing]')
    %end;
    %else %if &id=T009 or &id=T010 %then %do;
        strip(t.TXTVar)=coalescec(a.SITEID,'[Missing]')
    %end;
    %else %if &id=T011 %then %do;
        (t.ROWNUM=1 and a.RANDDT is not missing) or (t.ROWNUM=2 and a.TRTSDT is not missing)
        or (t.ROWNUM=3 and a.SAFFL='Y')
    %end;
    %else %if &id=T012 %then %do;
        (t.ROWNUM=1 and a.EOSDT is not missing) or (t.ROWNUM=2 and a.TRTEDT is not missing)
        or (t.ROWNUM=3 and a.TRTDURD is not missing) or (t.ROWNUM=4 and a.LSTALVDT is not missing)
    %end;
    %else %if &id=T013 %then %do;
        (t.ROWNUM=0 and a.SAFFL='N') or (t.ROWNUM=1 and a.RANDDT is not missing)
        or (t.ROWNUM=2 and a.RANDDT is missing) or (t.ROWNUM>2 and a.ARM=t.ARM)
    %end;
    %else %if &id=T014 %then %do;
        t.ROWNUM=0 or (t.ROWNUM=1 and a.TRTEDT is missing) or (t.ROWNUM=2 and a.TRTDURD is missing)
    %end;
    %else %if &id=T015 or &id=T016 %then %do;
        t.ROWNUM=0 or (t.ROWNUM=1 and a.EOSSTT='COMPLETED')
        or (t.ROWNUM=2 and a.EOSSTT='DISCONTINUED') or (t.ROWNUM=3 and missing(a.EOSSTT))
        or (t.ROWNUM=4 and a.EOSSTT not in (' ','COMPLETED','DISCONTINUED'))
    %end;
    %else %if &id=T017 %then %do;
        t.ROWNUM=case when missing(a.TRT01P) or missing(a.TRT01A) then 3
                      when a.TRT01P=a.TRT01A then 1 else 2 end
    %end;
%mend;

%macro qc_date(var);
    (case when missing(a.&var) then '[Missing]' else put(a.&var,yymmdd10.) end)
%mend;

%macro qc_subject_listing(id,filter=1=1,anchor=);
    %local nr;
    %if &Only ne ALL and %sysfunc(indexw(&Only,&id))=0 %then %return;
    proc sql noprint;
        create table _tlf_qraw as select * from adam.adsl where &filter;
        select count(*) into :nr trimmed from _tlf_qraw;
    quit;
    %guard(&id QC selection);
    %if &nr>0 %then %do;
        %qc_listing(&id,&nr);
    %end;
    proc sql;
        %if %length(&anchor) %then %do;
            insert into qc.SuiteChecks
                select "&id",'Profile population',count(*),&anchor from _tlf_qraw;
        %end;
        %if &nr=0 %then %do;
            insert into qc.SuiteChecks
                select "&id",'Empty message',count(*),1 from qc.&id.print
                where ROWNUM=0 and C1='No qualifying records';
        %end;
        insert into qc.SuiteChecks
            select "&id",'Subject keys or displayed values differ',count(*),0
            from _tlf_qraw as a full join (select * from qc.&id.print where ROWNUM>0) as p
            on a.USUBJID=p.C2
            where missing(a.USUBJID) or missing(p.C2)
            %if &id=L016 %then %do;
                or p.C1 ne %qc_date(DTHDT) or p.C3 ne a.TRT01A or p.C4 ne %qc_date(TRTEDT)
                or p.C5 ne (case when missing(a.LDDTHELD) then '[Missing]' else strip(put(a.LDDTHELD,best12.)) end)
                or p.C6 ne coalescec(a.DTHCAUS,'[Missing]')
            %end;
            %else %if &id=L027 %then %do;
                or p.C1 ne a.SITEID or p.C3 ne a.ARM or p.C4 ne a.SAFFL
                or p.C5 ne %qc_date(SCRFDT) or p.C6 ne %qc_date(RANDDT) or p.C7 ne %qc_date(TRTSDT)
            %end;
            %else %if &id=L028 %then %do;
                or p.C1 ne a.SITEID or p.C3 ne a.SAFFL or p.C4 ne %qc_date(RANDDT)
                or p.C5 ne %qc_date(TRTSDT) or p.C6 ne %qc_date(TRTEDT)
                or p.C7 ne (case when missing(a.RANDDT) or missing(a.TRTSDT) or missing(a.TRTEDT) then 'N' else 'Y' end)
            %end;
            %else %if &id=L035 %then %do;
                or p.C1 ne a.TRT01P or p.C3 ne a.TRT01A or p.C4 ne a.SITEID
                or p.C5 ne %qc_date(RANDDT) or p.C6 ne %qc_date(TRTSDT)
            %end;
            %else %if &id=L037 %then %do;
                or p.C1 ne a.TRT01A or p.C3 ne a.SITEID or p.C4 ne %qc_date(TRTSDT)
                or p.C5 ne %qc_date(TRTEDT) or p.C7 ne coalescec(a.EOSSTT,'[Missing]') or p.C8 ne %qc_date(EOSDT)
                or p.C6 ne (case when missing(a.TRTDURD) then '[Missing]' else strip(put(a.TRTDURD,best12.)) end)
            %end;
            %else %if &id=L038 %then %do;
                or p.C1 ne a.TRT01A or p.C3 ne a.SITEID or p.C4 ne %qc_date(TRTEDT)
                or p.C5 ne %qc_date(EOSDT) or p.C6 ne %qc_date(LSTALVDT) or p.C7 ne coalescec(a.DTHFL,'[Missing]')
            %end;
            %else %if &id=L045 %then %do;
                or p.C1 ne a.SITEID or p.C3 ne a.ARM or p.C4 ne %qc_date(SCRFDT)
                or p.C5 ne (case when a.RANDDT is missing then 'N' else 'Y' end)
                or p.C6 ne (case when a.TRTSDT is missing then 'N' else 'Y' end) or p.C7 ne a.SAFFL
            %end;
            %else %if &id=L052 %then %do;
                or p.C1 ne a.SITEID or p.C3 ne %qc_date(RANDDT) or p.C4 ne a.TRT01P
                or p.C5 ne a.TRT01A or p.C6 ne %qc_date(TRTSDT)
            %end;
            %else %if &id=L053 %then %do;
                or p.C1 ne a.TRT01A or p.C3 ne a.TRT01P or p.C4 ne %qc_date(RANDDT)
                or p.C5 ne %qc_date(TRTSDT)
                or p.C6 ne (case when missing(a.RANDDT) then '[Missing]'
                                 else strip(put(intck('day',a.RANDDT,a.TRTSDT),best12.)) end)
            %end;
            %else %if &id=L054 %then %do;
                or p.C1 ne a.SITEID or p.C3 ne %qc_date(SCRFDT) or p.C4 ne catx(' ',a.AGE,a.AGEU)
                or p.C5 ne a.SEX or p.C6 ne a.RACE or p.C7 ne a.ETHNIC
            %end;
            ;
    quit;
    %guard(&id listing QC);
%mend;
