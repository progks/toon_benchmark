/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : event_checks.sas
 Purpose   : Reconcile event selections, counts, statistics and displayed results
**************************************************************************/
/* QC uses a fresh join to ADSL and a separate selection specification. */
%macro event_profile_checks;
    %local anchor nr bad;
    %if &domain=ADAE %then %let anchor=1191;
    %else %if &domain=ADMH %then %let anchor=1818;
    %else %if &domain=ADCM %then %let anchor=7510;
    %else %let anchor=6315;
    %nobs(&src,nr);
    %if &nr ne &anchor %then %do; %fatal(&domain safety rows &nr differ from approved &anchor.); %end;
    proc sql noprint;
        select count(*) into :bad trimmed from &src where
        %if &domain=ADAE %then %do;
            (not missing(AESEV) and missing(_sev)) or
            (TRTEMFL='Y' and not missing(ASTDY) and ASTDY ne int(ASTDY))
        %end;
        %else %if &domain=ADEX %then %do;
            missing(PARAMCD) or missing(PARAM) or missing(PARAMN)
            or (PARAMCD in ('DOSE','PLDOSE') and upcase(EXDOSU) ne 'MG')
        %end;
        %else %if &domain=ADMH %then %do;
            missing(MHTERM) or MHPRESP not in ('Y','N',' ') or MHOCCUR not in ('Y','N',' ')
        %end;
        %else %do; missing(CMTRT) %end;
        ;
    quit;
    %guard(Checking &domain source assumptions);
    %if &bad %then %do; %fatal(&domain has &bad unsupported source values. Review the profile before reporting.); %end;
%mend;

%macro event_selection_check;
    %local whereq params nr;
    %let whereq=1=1;
    %if &domain=ADEX %then %do;
        %if &id=T018 %then %let params='TADJ','TADJAE';
        %else %if &id=T020 or &id=L041 %then %let params='TDURD','TDOSINT','TPDOSE','TDOSE';
        %else %if &id=T021 %then %let params='PDURD','PAVDDSE','PDOSINT';
        %else %if &id=L010 %then %let params='TADJAE','ADJAE';
        %else %if &id=L036 %then %let params='TADJ','ADJ','PADJ';
        %else %if &id=L039 %then %let params='DOSE';
        %else %if &id=L040 %then %let params='PLDOSE','DOSE';
        %else %if &id=L042 %then %let params='PDOSINT','PPDOSE','PDURD';
        %let whereq=a.PARAMCD in (&params);
    %end;
    %else %if &domain=ADMH %then %do;
        %if &kind=TABLE %then %let whereq=not (a.MHOCCUR='N' or (a.MHPRESP='Y' and a.MHOCCUR is missing));
        %else %if &id=L049 %then %let whereq=a.MHPRESP='Y';
        %else %if &id=L050 %then %let whereq=a.AENDT is not missing;
        %else %if &id=L051 %then %let whereq=a.AENDT is missing;
    %end;
    %else %if &domain=ADCM %then %do;
        %if &id=T026 or &id=T027 or &id=T031 or &id=L031 %then %let whereq=a.PREFL='Y';
        %else %if &id=T028 or &id=T029 or &id=T033 or &id=L030 %then %let whereq=a.ONTRTFL='Y';
        %else %if &id=T032 or &id=L032 %then %let whereq=a.FUPFL='Y';
    %end;
    %else %do;
        %if &kind=TABLE or &id=L009 or &id=L013 or &id=L014 %then %let whereq=a.TRTEMFL='Y';
        %if &id=T099 or &id=L001 or &id=L002 %then %let whereq=a.AESER='Y';
        %else %if &id=T100 %then %let whereq=a.AESEV='SEVERE';
        %else %if &id=T103 or &id=L015 %then %let whereq=a.AESDTH='Y';
        %else %if &id=T042 or &id=T078 or &id=T091 or &id=T101 or &id=L014 %then %let whereq=&whereq and a.AESEV='SEVERE';
        %else %if &id=T055 %then %let whereq=&whereq and a.ASTDY between 1 and 28;
        %else %if &id=T056 %then %let whereq=&whereq and a.ASTDY>28;
        %else %if &id=T057 or &id=T082 %then %let whereq=&whereq and a.AEREL='POSSIBLE';
        %else %if &id=T058 or &id=T083 %then %let whereq=&whereq and a.AEREL='PROBABLE';
        %else %if &id=T059 or &id=T088 or &id=L005 %then %let whereq=&whereq and a.AEOUT='NOT RECOVERED/NOT RESOLVED';
        %else %if &id=T060 or &id=T089 %then %let whereq=&whereq and a.AEOUT='RECOVERED/RESOLVED';
        %else %if &id=T080 or &id=L003 %then %let whereq=&whereq and a.AESHOSP='Y';
        %else %if &id=T081 or &id=L004 %then %let whereq=&whereq and a.AESLIFE='Y';
        %else %if &id=T084 %then %let whereq=&whereq and a.AEREL='REMOTE';
        %else %if &id=T085 %then %let whereq=&whereq and a.AEREL in (' ','NONE');
        %else %if &id=T086 %then %let whereq=&whereq and a.AESER='Y' and a.AEREL in ('PROBABLE','POSSIBLE');
        %else %if &id=T087 %then %let whereq=&whereq and a.AESEV='SEVERE' and a.AEREL in ('PROBABLE','POSSIBLE');
        %else %if &id=T090 or &id=T098 or &id=L013 %then %let whereq=&whereq and a.AESER='Y';
        %else %if &id=T092 or &id=L009 %then %let whereq=&whereq and p.EOSSTT='DISCONTINUED';
        %else %if &id=T093 %then %let whereq=&whereq and p.EOSSTT='COMPLETED';
        %else %if &id=L006 %then %let whereq=a.AENDT is missing;
        %else %if &id=L007 %then %let whereq=a.AESEV='SEVERE' and a.ADURN is not missing;
        %else %if &id=L008 %then %let whereq=a.AESEV='SEVERE' and a.ADURN is missing;
        %else %if &id=L012 %then %let whereq=a.TRTEMFL is missing;
    %end;
    proc sql noprint;
        create table _tlf_ref as
        select a.*,p.TRT01A as qarm,p.SEX as qsex,p.AGEGR1 as qage,p.EOSSTT as qstatus
        from adam.&domain as a inner join adam.adsl as p
        on a.STUDYID=p.STUDYID and a.USUBJID=p.USUBJID
        where p.SAFFL='Y' and (&whereq);
        select count(*) into :nr trimmed from _tlf_ref;
        insert into _tlf_report_checks
            select "&id",'Selected source records',count(*),&nr from _tlf_sel;
        insert into _tlf_report_checks
            select "&id",'Source key or treatment mismatches',count(*),0
            from _tlf_ref as r full join _tlf_sel as s
              on r.USUBJID=s.USUBJID and r.&key=s.&key
            where missing(r.USUBJID) or missing(s.USUBJID) or r.qarm ne s._TRTLBL;
        %if &domain=ADEX %then %do;
            insert into _tlf_report_checks
                select "&id",'Available parameter count',count(distinct PARAMCD),%sysfunc(countw(%superq(params),%str(,)))
                from _tlf_ref;
        %end;
    quit;
    %guard(&id reference selection);
%mend;

%macro event_cutoff_check;
    %local term;
    %if &id=T029 %then %let term=CMDECOD;
    %else %let term=AEDECOD;
    proc sql;
        create table _tlf_qualified as
        select distinct r.&term from _tlf_ref as r inner join
          (select TRT01A,count(*) as pop from adam.adsl where SAFFL='Y' group by TRT01A) as p
          on r.qarm=p.TRT01A group by r.&term,r.qarm,p.pop
          having count(distinct r.USUBJID)>floor(p.pop/50);
        create table _tlf_filtered as
        select * from _tlf_ref where &term in (select &term from _tlf_qualified);
        insert into _tlf_report_checks
            select "&id",'Strict cutoff record mismatches',count(*),0
            from _tlf_filtered as r full join _tlf_terms as s on r.USUBJID=s.USUBJID and r.&key=s.&key
            where missing(r.USUBJID) or missing(s.USUBJID);
    quit;
    data _tlf_ref; set _tlf_filtered; run;
    %guard(&id actual-arm threshold QC);
%mend;

%macro event_numeric_checks;
    %local cat;
    %if &id=T036 %then %let cat=AEBODSYS;
    %else %if &id=T037 %then %let cat=AESEV;
    %else %if &id=T038 %then %let cat=AEOUT;
    %else %if &id=T040 %then %let cat=AEREL;
    proc sql;
        create table _tlf_qvalue as
        %if &domain=ADEX %then %do;
            select qarm,PARAM as measure,AVAL as val from _tlf_ref
        %end;
        %else %if &id=T039 %then %do;
            select qarm,'Maximum known duration' as measure,max(ADURN) as val
            from _tlf_ref group by qarm,USUBJID
        %end;
        %else %do;
            select qarm,coalescec(&cat,'[Missing]') as measure,ADURN as val from _tlf_ref
        %end;
        ;
        create table _tlf_qstats as
        select d.COLID,r.measure,count(r.val) as n,count(*)-count(r.val) as nm,
               avg(r.val) as av,std(r.val) as std,min(r.val) as low,max(r.val) as high
        from _tlf_qvalue as r inner join qc.Denominators as d on r.qarm=d._TRTLBL or d._TRTLBL='Total'
        group by d.COLID,r.measure;
        insert into _tlf_report_checks
            select "&id",'N / missing / mean / SD / range mismatches',count(*),0
            from _tlf_qstats as q full join qc.&id.stats as s
              on q.COLID=s.COLID and q.measure=s.measure
            where coalesce(q.n,0) ne s.n or coalesce(q.nm,0) ne s.nm-s.absent
               or missing(q.av) ne missing(s.avg) or missing(q.std) ne missing(s.sd)
               or abs(q.av-s.avg)>1e-7 or abs(q.std-s.sd)>1e-7 or q.low ne s.lo or q.high ne s.hi;
        %if &domain=ADEX %then %do;
            insert into _tlf_report_checks
                select "&id",'Population including absent parameters',count(*),0
                from qc.&id.stats as s inner join qc.Denominators as d on s.COLID=d.COLID
                where s.n+s.nm ne d.DENOM or s.absent>s.nm;
        %end;
    quit;
    %guard(&id numeric QC);
%mend;

%macro event_calendar_checks;
    proc sql;
        create table _tlf_qdays as
        select r.qarm,r.USUBJID,
        %if &_NCOL=7 %then %do; r.ASTDY %end;
        %else %do; case when r.ASTDY<=7 then 1 when r.ASTDY<=28 then 2 else 3 end %end;
          as daycol,
          min(case r.AESEV when 'SEVERE' then 1 when 'MODERATE' then 2 when 'MILD' then 3 else 4 end) as priority
        from _tlf_ref as r where r.ASTDY>0
        %if &_NCOL=7 %then %do; and r.ASTDY<=7 %end;
        %if &id=T063 or &id=T068 %then %do;
            and not exists (select * from _tlf_ref as f where f.USUBJID=r.USUBJID
                            and f.ASTDY is not missing and f.ASTDY<r.ASTDY)
        %end;
        group by r.qarm,r.USUBJID,3;
        insert into _tlf_report_checks
            select "&id",'Calendar subject / tie / severity mismatches',count(*),0 from
            (select c.SOCN,c.ROWNUM,c.COLID,c.n,count(q.USUBJID) as expected
             from qc.&id.calendar as c inner join qc.Denominators as d on d.COLID=c.SOCN
             left join _tlf_qdays as q on (q.qarm=d._TRTLBL or d._TRTLBL='Total') and c.COLID=q.daycol
               and (c.ROWNUM=0 or c.ROWNUM=ifn(q.priority=4,4,4-q.priority))
             group by c.SOCN,c.ROWNUM,c.COLID,c.n having c.n ne calculated expected);
    quit;
    %guard(&id calendar QC);
%mend;

/* Reconstruct the expected row keys from the independent reference selection.
   Group by the actual treatment text, and pool only at the end. */
%macro event_reference_rows;
    %local qsrc qparent qchild;
    %let qsrc=_tlf_ref;
    %if &domain=ADMH %then %do; %let qparent=MHBODSYS; %let qchild=MHDECOD; %end;
    %else %if &domain=ADCM %then %do;
        %let qparent=CMCLAS; %let qchild=CMDECOD;
        %if &id=T030 or &id=T031 or &id=T033 %then %let qparent=CMROUTE;
    %end;
    %else %if &id=T049 or &id=T050 %then %do;
        %let qparent=AEREL;
        %if &id=T049 %then %let qchild=AESEV;
        %else %let qchild=AEOUT;
    %end;
    %else %if &id=T051 %then %do; %let qparent=AEBODSYS; %let qchild=AEREL; %end;
    %else %if &id ge T077 and &id le T093 %then %do; %let qparent=AEBODSYS; %let qchild=AEDECOD; %end;
    %if (&id ge T052 and &id le T060) or &id=T105 %then %do;
        proc sql;
            create table _tlf_qsubjects as
            select p.USUBJID,p.TRT01A as qarm,p.SEX as qsex,p.AGEGR1 as qage,count(r.AESEQ) as events,
                sum(r.AESEV='SEVERE') as severe,sum(r.AESEV='MODERATE') as moderate,sum(r.AESEV='MILD') as mild
            from adam.adsl as p left join _tlf_ref as r on p.USUBJID=r.USUBJID where p.SAFFL='Y'
            group by p.USUBJID,p.TRT01A,p.SEX,p.AGEGR1;
        quit;
        %let qsrc=_tlf_qsubjects;
    %end;
    %if (&id ge T041 and &id le T045) or &id=T104 %then %do;
        data _tlf_qtime;
            length section $200;
            set _tlf_ref;
            %if &id=T043 %then %do; section=coalescec(AEBODSYS,'[Missing]'); %end;
            %else %if &id=T044 %then %do; section=coalescec(AEREL,'[Missing]'); %end;
            %else %if &id=T045 %then %do; section=coalescec(AESEV,'[Missing]'); %end;
            %else %do; section='First qualifying onset'; %end;
            unknown=missing(ASTDY);
        run;
        proc sort data=_tlf_qtime; by USUBJID section unknown ASTDY; run;
        data _tlf_qearly;
            set _tlf_qtime;
            by USUBJID section;
            retain earliest;
            if first.section then earliest=ASTDY;
            %if &id ne T104 %then %do; if first.section; %end;
        run;
        %let qsrc=_tlf_qearly;
    %end;
    data _tlf_qrows;
        length subject $100 panel $80 section item $200;
        set &qsrc;
        subject=USUBJID; panel='All'; weight=1; item=' ';
        %if &id=T023 or &id=T047 or &id=T053 or &id=T095 %then %do; panel=qsex; %end;
        %if &id=T027 or &id=T048 or &id=T054 or &id=T079 or &id=T097 %then %do; panel=qage; %end;
        %if &id=T092 or &id=T093 or &id=T102 %then %do; panel=qstatus; %end;
        %if &id=T024 %then %do;
            if ASTDY>=1 then panel='On/after dose';
            else if ASTDY<0 and not missing(ASTDY) then panel='Before dose';
            else panel='Unknown start';
        %end;
        %if &id=T025 %then %do; panel=ifc(AENDT>.,'End date recorded','End date missing'); %end;
        %if &id=T085 %then %do; panel=ifc(AEREL='NONE','Relationship NONE','Relationship missing'); %end;
        %if %length(&qparent) %then %do;
            section='Any qualifying record'; output;
            section=&qparent;
            %if &qparent=CMROUTE %then %do; if missing(section) then section='[Missing route]'; %end;
            %else %if &qparent=AEREL %then %do; if missing(section) then section='[Missing relationship]'; %end;
            %else %do; if missing(section) then section='[Missing class]'; %end;
            output;
            item=&qchild;
            %if &qchild=AEREL %then %do; if missing(item) then item='[Missing relationship]'; %end;
            %else %do; if missing(item) then item='[Missing term]'; %end;
            output;
        %end;
        %else %if &id=T018 %then %do;
            section=ifc(PARAMCD='TADJAE','Adjusted due to AE during study','Dose adjusted during study');
            item=coalescec(AVALC,'[Unknown - blank]'); output;
        %end;
        %else %if &id ge T041 and &id le T045 %then %do;
            output;
            if missing(ASTDY) then item='Unknown';
            else if ASTDY>168 then item='After Week 24 (>168)';
            else if ASTDY>84 then item='Weeks 13-24 (85-168)';
            else if ASTDY>28 then item='Weeks 5-12 (29-84)';
            else if ASTDY>7 then item='Weeks 2-4 (8-28)';
            else if ASTDY>0 then item='Week 1 (1-7)';
            else item='Nonpositive';
            output;
        %end;
        %else %if &id ge T046 and &id le T048 %then %do;
            section='Any TEAE'; output; item=coalescec(AEREL,'[Missing]'); output;
        %end;
        %else %if &id ge T052 and &id le T060 %then %do;
            section='Maximum severity';
            if severe then item='Severe';
            else if moderate then item='Moderate';
            else if mild then item='Mild';
            else if events then item='Unknown';
            else item='No qualifying TEAE';
            output;
        %end;
        %else %if &id=T061 %then %do;
            section='Event severity'; item=coalescec(AESEV,'[Missing]'); output;
        %end;
        %else %if &id=T105 %then %do;
            section='TEAEs per subject'; weight=events;
            if events=0 then item='None';
            else if events=1 then item='1';
            else if events<5 then item='2-4';
            else if events<10 then item='5-9';
            else item='10 or more';
            output;
        %end;
        %else %if &id=T104 %then %do;
            if ASTDY>28 then item='After Day 28';
            else if ASTDY>7 then item='Days 8-28';
            else if ASTDY>=1 then item='Days 1-7';
            else item='Other or unknown';
            section='Any onset'; output;
            if earliest=ASTDY then do; section='First onset'; output; end;
        %end;
        %else %do;
            section='Any selected event'; output;
            %if &id=T096 or &id=T097 %then %do;
                section='Criterion set to Y';
                if AESDTH='Y' then do; item='Death (AESDTH)'; output; end;
                if AESHOSP='Y' then do; item='Hospitalization (AESHOSP)'; output; end;
                if AESER='Y' then do; item='Serious (AESER)'; output; end;
                if AESLIFE='Y' then do; item='Life-threatening (AESLIFE)'; output; end;
            %end;
            %else %if &id=T099 or &id=T100 or &id=T103 %then %do;
                section='Treatment emergence'; item='TRTEMFL: '||coalescec(TRTEMFL,'[Blank]'); output;
                %if &id=T103 %then %do;
                    section='Seriousness'; item='AESER: '||coalescec(AESER,'[Blank]'); output;
                    section='Joint flag status';
                    item='AESER='||trim(coalescec(AESER,'[Blank]'))||' / TRTEMFL='||coalescec(TRTEMFL,'[Blank]'); output;
                %end;
            %end;
            %else %do;
                section='Outcome'; item=coalescec(AEOUT,'[Missing]'); output;
                %if &id=T101 %then %do; section='Relationship'; item=coalescec(AEREL,'[Missing]'); output; %end;
                %else %do; section='Severity'; item=coalescec(AESEV,'[Missing]'); output; %end;
                %if &id=T095 or &id=T102 %then %do; section='Seriousness'; item=coalescec(AESER,'[Missing]'); output; %end;
            %end;
        %end;
        keep qarm subject panel section item weight;
    run;
%mend;

%macro event_count_checks;
    %local stratum;
    %if &id=T023 or &id=T047 or &id=T053 or &id=T095 %then %let stratum=SEX;
    %if &id=T027 or &id=T048 or &id=T054 or &id=T079 or &id=T097 %then %let stratum=AGEGR1;
    %if &id=T092 or &id=T093 or &id=T102 %then %let stratum=EOSSTT;
    %event_reference_rows;
    proc sql;
        create table _tlf_qcounts as
        select d.COLID,r.panel,r.section,r.item,count(distinct r.subject) as n,sum(r.weight) as m
        from _tlf_qrows as r inner join qc.Denominators as d
          on r.qarm=d._TRTLBL or d._TRTLBL='Total'
        group by d.COLID,r.panel,r.section,r.item;
        insert into _tlf_report_checks
            select "&id",'Subject / record / pooled count mismatches',count(*),0
            from _tlf_qcounts as q full join qc.&id.counts as c
              on q.COLID=c.COLID and q.panel=c._panel and q.section=c._section and q.item=c._item
            where coalesce(q.n,0) ne c.n or coalesce(q.m,0) ne c.m or (c.n>0 and not c.SHOWSTAT);
        create table _tlf_qden as
        select d.COLID,
          %if %length(&stratum) %then %do; p.&stratum %end;
          %else %do; 'All' %end; as subgroup,count(*) as pop
        %if &id=T061 %then %do;
            from _tlf_ref as p inner join qc.Denominators as d on p.qarm=d._TRTLBL or d._TRTLBL='Total'
        %end;
        %else %do;
            from adam.adsl as p inner join qc.Denominators as d on p.TRT01A=d._TRTLBL or d._TRTLBL='Total'
            where p.SAFFL='Y'
        %end;
        group by d.COLID %if %length(&stratum) %then %do; ,p.&stratum %end; ;
        create table _tlf_qdisplay as
        select c.*,v.VALUE,coalesce(q.pop,0) as pop
        from qc.&id.counts as c left join _tlf_qden as q on c.COLID=q.COLID
          %if %length(&stratum) %then %do; and c._panel=q.subgroup %end;
        left join _tlf_cells as v on c.COLID=v.COLID and c.SOCN=v.SOCN and c.ROWNUM=v.ROWNUM;
    quit;
    data _tlf_qbad;
        set _tlf_qdisplay;
        length expect $60;
        %if &id=T061 %then %do; k=m; %end;
        %else %do; k=n; %end;
        expect=' ';
        if SHOWSTAT then do;
            if pop=0 then expect='0/0 (NE)';
            else do;
                expect=strip(put(k,best12.));
                %if %length(&stratum) or &id=T061 %then %do; expect=cats(expect,'/',pop); %end;
                expect=catx(' ',expect,cats('(',put(round(100*k/pop,0.1),6.1),'%)'));
            end;
        end;
        if denom ne pop or VALUE ne expect;
    run;
    proc sql;
        insert into _tlf_report_checks
            select "&id",'Denominator / percentage mismatches',count(*),0 from _tlf_qbad;
    quit;
    %guard(&id grouped count QC);
%mend;

%macro event_listing_checks;
    %local expected i param params;
    proc sql noprint;
        %if &id=L040 %then %do;
            create table _tlf_qpairs as
            select USUBJID,EXSEQ,qarm,min(ASTDT) as start,max(AENDT) as finish,
                max(case when PARAMCD='DOSE' then AVAL else . end) as actual,
                max(case when PARAMCD='PLDOSE' then AVAL else . end) as planned,
                max(case when PARAMCD='DOSE' then ASEQ else . end) as actseq,
                max(case when PARAMCD='PLDOSE' then ASEQ else . end) as planseq
            from _tlf_ref group by USUBJID,EXSEQ,qarm;
            select count(*) into :expected trimmed from _tlf_qpairs;
            insert into _tlf_report_checks
                select "&id",'Unmatched interval or paired dose mismatches',count(*),0
                from _tlf_qpairs as r full join qc.&id.print as l
                  on r.USUBJID=l.C2 and r.EXSEQ=input(l.C3,best32.)
                where missing(r.USUBJID) or missing(l.C2) or r.qarm ne l.C1
                  or l.C4 ne ifc(missing(r.start),'[Missing]',put(r.start,date9.))
                  or l.C5 ne ifc(missing(r.finish),'[Missing]',put(r.finish,date9.))
                  or l.C6 ne ifc(missing(r.planned),'[Missing]',strip(put(r.planned,best16.)))
                  or l.C7 ne ifc(missing(r.actual),'[Missing]',strip(put(r.actual,best16.)))
                  or l.C8 ne case when missing(r.actseq) then 'Planned only'
                                  when missing(r.planseq) then 'Actual only' else 'Paired' end;
        %end;
        %else %if &id=L041 or &id=L042 %then %do;
            select count(*) into :expected trimmed from adam.adsl where SAFFL='Y';
            %if &id=L041 %then %let params=TDOSE TPDOSE TDURD TDOSINT;
            %else %let params=PPDOSE PDURD PDOSINT;
            %do i=1 %to %sysfunc(countw(&params));
                %let param=%scan(&params,&i);
                insert into _tlf_report_checks
                    select "&id","&param missing record / display mismatches",count(*),0
                    from (select * from adam.adsl where SAFFL='Y') as p full join qc.&id.print as l on p.USUBJID=l.C2
                    left join _tlf_ref as r on p.USUBJID=r.USUBJID and r.PARAMCD="&param"
                    where missing(p.USUBJID) or missing(l.C2) or p.TRT01A ne l.C1
                      or l.C%eval(&i+2) ne case when missing(r.USUBJID) then '[No record]'
                            when missing(r.AVAL) then '[Missing]' else strip(put(r.AVAL,best16.)) end;
            %end;
        %end;
        %else %do;
            select count(*) into :expected trimmed from _tlf_ref;
            insert into _tlf_report_checks
                select "&id",'Printed source key / treatment / term mismatches',count(*),0
                from _tlf_ref as r full join (select * from qc.&id.print where not missing(C2)) as l
                  on r.USUBJID=l.C2 and r.&key=input(l.C3,best32.)
                where missing(r.USUBJID) or missing(l.C2) or r.qarm ne l.C1
                %if &domain=ADAE %then %do; or r.AEDECOD ne l.C4 %end;
                %if &id=L015 %then %do;
                    or l.C9 ne ifc(r.AESER='Y' and r.AEOUT='FATAL','Concordant','Check flags')
                %end;
                %if &domain=ADCM %then %do; or r.CMTRT ne l.C4 %end;
                %if &id=L048 %then %do; or r.MHTERM ne l.C6 %end;
                %if &id=L049 or &id=L050 or &id=L051 %then %do; or r.MHTERM ne l.C5 %end;
                %if &id=L010 or &id=L036 %then %do;
                    or r.PARAMCD ne l.C4 or coalescec(r.AVALC,'[Missing]') ne l.C8
                %end;
                %if &id=L039 %then %do;
                    or l.C9 ne ifc(missing(r.AVAL),'[Missing]',strip(put(r.AVAL,best16.)))
                %end;
                ;
        %end;
        insert into _tlf_report_checks
            select "&id",'Printable records',count(*),&expected from qc.&id.print where not missing(C2);
        insert into _tlf_report_checks
            select "&id",'Distinct detail rows in PROC REPORT',count(distinct ROWNUM),max(1,&expected)
            from qc.&id.report where missing(_BREAK_);
    quit;
    %guard(&id printed listing QC);
%mend;

%macro event_output_checks;
    %local nprint;
    %nobs(qc.&id.print,nprint);
    %if not &_ok %then %do; %fatal(%superq(_reason)); %end;
    %if &_empty %then %do;
        proc sql;
            insert into _tlf_report_checks
                select "&id",'Empty reference records',count(*),0 from _tlf_ref;
            insert into _tlf_report_checks
                select "&id",'Empty message',count(*),1 from qc.&id.print where
                %if &kind=TABLE %then %do; TXTVar='No qualifying analysis records' %end;
                %else %do; C1='No qualifying records' %end;
                ;
        quit;
    %end;
    %if &kind=LISTING %then %do; %event_listing_checks; %end;
    %else %do;
        proc sql;
            insert into _tlf_report_checks
                select "&id",'Detail row count in PROC REPORT',count(*),&nprint from qc.&id.report
                where missing(_BREAK_) and not missing(TXTVar);
            insert into _tlf_report_checks
                select "&id",'Column count',count(distinct COLID),
                  %if &id=T062 or &id=T063 %then %do; 7 %end;
                  %else %if &id=T067 or &id=T068 %then %do; 3 %end;
                  %else %do; 4 %end;
                from qc.&id.cells;
            insert into _tlf_report_checks
                select "&id",'Duplicate printable table keys',count(*),0 from
                (select PAGE_VAL,SOCN,ROWNUM,count(*) as reps from qc.&id.print
                 group by PAGE_VAL,SOCN,ROWNUM having calculated reps>1);
            %if &id=T096 %then %do;
                insert into _tlf_report_checks
                    select 'T096','Seriousness criterion columns',count(*),16 from qc.T096cells
                    where ROWNUM between 1 and 4 and COLID between 1 and 4;
            %end;
        quit;
    %end;
    %guard(&id final output checks);
%mend;
