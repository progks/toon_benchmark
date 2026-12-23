/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : measurement_checks.sas
 Purpose   : Reconcile measurements, classifications, severity and displayed results
**************************************************************************/
/* Independent eligibility queries against ADaM. Counts are anchored to the
   approved aggregate profile where the selection is available there. */
%macro measure_reference;
    %local q anchor nr;
    %if &id=T004 %then %do;
        %let q=a.ABLFL='Y' and a.PARAMCD in ('SYSBP','PULSE','DIABP'); %let anchor=2286;
    %end;
    %else %if &id=T034 or &id=L055 %then %do;
        %let q=a.DTYPE is missing and a.PARAMCD in ('PULSE','MAP','SYSBP','DIABP');
        %if &id=T034 %then %let q=&q and a.AVISIT like 'Week %';
        %else %let anchor=32824;
    %end;
    %else %if &id=T035 or &id=L056 %then %do;
        %let q=a.DTYPE is missing and a.PARAMCD in ('BMI','BSA','TEMP','WEIGHT');
        %if &id=T035 %then %do; %let q=&q and a.AVISIT like 'Week %'; %let anchor=6162; %end;
        %else %let anchor=8870;
    %end;
    %else %if &id=T064 %then %let q=a.PARAMCD in ('DIABP','SYSBP') and a.DTYPE=' ' and
        (a.ABLFL='Y' or a.AVISIT like 'Week %');
    %else %if &id=T065 %then %let q=a.PARAMCD in ('QT','QTCBR','QTCFR') and a.DTYPE=' '
        and a.ATPT ne ' ' and a.AVISIT ne ' ';
    %else %if &domain=ADPC %then %do;
        %let q=a.PARAMCD='XAN' and a.ATPT ne 'Pre-dose' and a.DTYPE=' ' and a.ANL02FL='Y';
        %let anchor=2856;
    %end;
    %else %if &domain=ADLB and &kind=TABLE %then %do;
        %let q=a.AVISIT in ('Week 2','Week 4','Week 6','Week 8','Week 12','Week 16','Week 20','Week 24','Week 26')
            and a.ANL01FL='Y' and a.ABLFL ne 'Y' and a.DTYPE in (' ','CALCULATION');
        %if &id=T069 %then %do;
            %let q=&q and a.PARAMCD in ('ALT','ALKPH','BILI','AST'); %let anchor=5584;
        %end;
        %else %if &id=T070 %then %do;
            %let q=&q and a.PARAMCD in ('PLAT','WBC','HGB'); %let anchor=4152;
        %end;
        %else %do;
            %let q=&q and a.PARAMCD in ('POTAS','BUN','CREAT','SODIUM'); %let anchor=5619;
        %end;
    %end;
    %else %if &domain=ADAE %then %do;
        %let q=a.TRTEMFL='Y';
        %if &id=T074 %then %let q=&q and (a.AEREL='PROBABLE' or a.AEREL='POSSIBLE');
        %else %let anchor=1122;
    %end;
    %else %if &id=T106 %then %let q=a.PARAMCD='BFLAG1';
    %else %if &id=T107 or &id=T123 or &id=T124 %then %let q=a.PARAMCD='ADASTAT1';
    %else %if &id=T108 %then %do; %let q=a.PARAMCD='NABSTAT1'; %let anchor=145; %end;
    %else %if &id=T109 %then %let q=a.PARAMCD in ('ENHANC1','INDUCD1');
    %else %if &id=T110 %then %let q=a.PARAMCD in ('TRANADA1','PERSADA1');
    %else %if &id=T111 %then %let q=a.PARAMCD in ('EMERNEG1','EMERPOS1');
    %else %if &id=T112 %then %let q=a.PARAMCD in ('NOTRREL1','TRUNAFF1');
    %else %if &id=T113 %then %let q=a.PARAMCD='TIMADA1';
    %else %if &id=T114 %then %let q=a.PARAMCD='ADADUR1';
    %else %if &id=T115 or &id=T125 %then %let q=a.PARAMCD='ADASTTV1';
    %else %if &id=T116 %then %let q=a.PARAMCD='PBFLAGV1' and a.AVISIT ne 'BASELINE' and a.ABLFL ne 'Y';
    %else %if &id=T117 %then %let q=a.PARAMCD='TFLAGV1' and a.AVISIT ne 'BASELINE' and a.ABLFL ne 'Y';
    %else %if &id=T118 %then %do; %let q=a.PARAMCD in ('RESULT1','RESULT2'); %let anchor=691; %end;
    %else %if &id=T119 or &id=T126 or &id=T127 %then %let q=a.PARAMCD='BABXANOM';
    %else %if &id=T120 %then %do; %let q=a.PARAMCD in ('TMAX','CMAX'); %let anchor=336; %end;
    %else %if &id=T121 %then %do; %let q=a.PARAMCD in ('AUCALL','CLST','AUCLST'); %let anchor=1512; %end;
    %else %if &id=T122 %then %do; %let q=a.PARAMCD in ('LAMZNPT','LAMZHL','LAMZ'); %let anchor=504; %end;
    %else %if &id=L017 or &id=L018 %then %do;
        %let q=a.DTYPE=' ' and a.PARAMCD in ('PULSE','SYSBP','DIABP');
        %if &id=L017 %then %let q=&q and a.ATPT like 'AFTER LYING%';
        %else %let q=&q and a.ATPT like 'AFTER STANDING%';
    %end;
    %else %if &id=L019 %then %do; %let q=a.EGSEQ is not missing and a.DTYPE=' '; %let anchor=26717; %end;
    %else %if &id=L020 %then %do; %let q=a.DTYPE='AVERAGE'; %let anchor=19159; %end;
    %else %if &id=L021 %then %do; %let q=a.LBCAT='HEMATOLOGY'; %let anchor=30609; %end;
    %else %if &id=L022 %then %let q=a.LBCAT='HEMATOLOGY' and (a.ANRIND='HIGH' or a.ANRIND='LOW');
    %else %if &id=L023 %then %do; %let q=a.LBCAT='CHEMISTRY'; %let anchor=45158; %end;
    %else %if &id=L024 %then %let q=a.LBCAT='CHEMISTRY' and (a.ANRIND='HIGH' or a.ANRIND='LOW');
    %else %if &id=L025 %then %do; %let q=a.PARAMCD='TEMP' and a.DTYPE=' '; %let anchor=2720; %end;
    %else %if &id=L034 %then %do;
        %let q=a.PARAMCD in ('BSA','BMI','HEIGHT','WEIGHT') and a.ABLFL='Y'; %let anchor=1016;
    %end;
    %else %if &id=L043 %then %do; %let q=a.PARAMCD in ('RESULT1','BABXANOM'); %let anchor=898; %end;
    %else %if &id=L044 %then %do; %let q=a.PARAMCD in ('RESULT2','NABXANOM'); %let anchor=484; %end;
    %else %if &id=L046 %then %do; %let q=a.LBCAT='URINALYSIS'; %let anchor=7282; %end;
    %else %if &id=L047 %then %let q=a.PARAMCD in ('BILI','ALKPH','AST','ALT');
    %else %do; %fatal(No independent selection for &id); %end;
    proc sql noprint;
        create table _tlf_ref3 as
        select a.*,p.TRT01A as qarm,p.SEX as qsex,p.AGEGR1 as qage
        from adam.&domain as a inner join adam.adsl as p on a.STUDYID=p.STUDYID and a.USUBJID=p.USUBJID
        where p.SAFFL='Y' and (&q);
        select count(*) into :nr trimmed from _tlf_ref3;
        insert into _tlf_report_checks
            select "&id",'Selected source records',count(*),&nr from _tlf_sel;
        %if %length(&anchor) %then %do;
            insert into _tlf_report_checks
                select "&id",'Profile record anchor',count(*),&anchor from _tlf_ref3;
        %end;
        insert into _tlf_report_checks
            select "&id",'Source key or actual arm mismatches',count(*),0
            from _tlf_ref3 as a full join _tlf_sel as s on a.USUBJID=s.USUBJID and a.&key=s.&key
            %if &domain=ADPP %then %do; and a.PARAMCD=s.PARAMCD %end;
            where missing(a.USUBJID) or missing(s.USUBJID) or a.qarm ne s._TRTLBL;
    quit;
    %guard(Checking &id eligibility);
    %if &nr=0 %then %do; %fatal(Unexpected empty &id selection for the profiled study. Review input before release.); %end;
%mend;

%macro measure_class_checks;
    %local unit;
    %let unit=count(distinct r.USUBJID);
    %if &id=T118 %then %let unit=count(*);
    proc sql;
        create table _tlf_qcat as
        select a.USUBJID,a.qarm,
        %if &domain=ADLB %then %do;
            catx(' / ',a.PARAM,a.AVISIT,catx(' ','Baseline:',coalescec(a.BNRIND,'[Missing]'))) as section length=300,
            coalescec(a.ANRIND,'[Missing]') as item length=100,0 as evaluable
        %end;
        %else %do;
            catx(' / ',a.PARAMCD,a.AVISIT,
                 case when a.AVISIT='OVERALL' then ' ' else coalescec(a.DTYPE,'No DTYPE') end
                 %if &id=T123 %then %do; ,catx(' ','Sex:',a.qsex) %end;
                 %if &id=T124 %then %do; ,catx(' ','Age:',a.qage) %end;
                 %if &id=T125 %then %do; ,catx(' ','Baseline:',coalescec(b.AVALC,'[Missing]')) %end;
            ) as section length=300,
            coalescec(a.AVALC,'[Missing]') as item length=100,(cmiss(a.AVAL,a.AVALC)=0) as evaluable
        %end;
        from _tlf_ref3 as a
        %if &id=T125 %then %do;
            inner join adam.adab as b on a.STUDYID=b.STUDYID and a.USUBJID=b.USUBJID and b.PARAMCD='BFLAG1'
        %end;
        ;
        create table _tlf_qden3 as
        select r.section,d.COLID,&unit as denom,sum(r.evaluable) as evaln
        from _tlf_qcat as r inner join qc.Denominators as d on r.qarm=d._TRTLBL or d._TRTLBL='Total'
        group by r.section,d.COLID;
        create table _tlf_qfreq3 as
        select r.section,r.item,d.COLID,&unit as n
        from _tlf_qcat as r inner join qc.Denominators as d on r.qarm=d._TRTLBL or d._TRTLBL='Total'
        group by r.section,r.item,d.COLID;
        insert into _tlf_report_checks
            select "&id",'Original result category frequency mismatches',count(*),0 from _tlf_qfreq3 as q
            full join (select * from qc.&id.counts where ord=2) as c
            on c.COLID=q.COLID and c.section=q.section and c.item=q.item
            where coalesce(q.n,0) ne c.n;
        insert into _tlf_report_checks
            select "&id",'Stratum denominator and evaluable mismatches',count(*),0 from qc.&id.counts as c
            left join _tlf_qden3 as q on c.section=q.section and c.COLID=q.COLID
            where c.denom ne coalesce(q.denom,0) or (c.ord=0 and c.n ne c.denom)
               or (c.ord=1 and c.n ne coalesce(q.evaln,0));
        %if &id=T106 or &id=T116 or &id=T117 %then %do;
            insert into _tlf_report_checks
                select "&id",'Evaluable subject visits',sum(n),
                %if &id=T106 %then %do; 252 %end; %else %do; 196 %end;
                from qc.&id.counts where ord=1 and COLID=&_NCOL;
        %end;
    quit;
    %guard(Checking &id category counts);
%mend;

%macro measure_grade_checks;
    %local subgroup;
    %let subgroup='All';
    %if &id=T073 %then %let subgroup=qsex;
    %if &id=T075 %then %let subgroup=qage;
    proc sql;
        create table _tlf_qgrade as
        select USUBJID,qarm,&subgroup as stratum length=20,
            coalescec(AEBODSYS,'[Missing SOC]') as soc length=100,
            coalescec(AEDECOD,'[Missing PT]') as pt length=100,
            case AESEV when 'SEVERE' then 1 when 'MODERATE' then 2 when 'MILD' then 3 else 4 end as priority
        from _tlf_ref3;
        create table _tlf_qmax as
        select USUBJID,qarm,stratum,soc,pt,min(priority) as worst
        from _tlf_qgrade group by USUBJID,qarm,stratum,soc,pt
        union all
        select USUBJID,qarm,stratum,soc,' ',min(priority)
        from _tlf_qgrade group by USUBJID,qarm,stratum,soc
        union all
        select USUBJID,qarm,stratum,' ',' ',min(priority)
        from _tlf_qgrade group by USUBJID,qarm,stratum;
        create table _tlf_qsums as
        select q.stratum,q.soc,q.pt,d.COLID,count(*) as anyn,sum(q.worst=3) as mild,
            sum(q.worst=2) as moderate,sum(q.worst=1) as severe,sum(q.worst=4) as unknown
        from _tlf_qmax as q inner join qc.Denominators as d on q.qarm=d._TRTLBL or d._TRTLBL='Total'
        group by q.stratum,q.soc,q.pt,d.COLID;
        insert into _tlf_report_checks
            select "&id",'Independent Any / SOC / PT grade mismatches',count(*),0
            from qc.&id.counts as c full join _tlf_qsums as q
            on c.stratum=q.stratum and c.soc=q.soc and c.pt=q.pt and c.COLID=q.COLID
            where c.n ne coalesce(case c.ROWNUM when 0 then q.anyn when 1 then q.mild
                                  when 2 then q.moderate when 3 then q.severe else q.unknown end,0);
        insert into _tlf_report_checks
            select "&id",'Safety denominators by stratum',count(*),0
            from (select distinct stratum,COLID,denom from qc.&id.counts) as c
            inner join qc.Denominators as d on d.COLID=c.COLID
            where c.denom ne (select count(*) from adam.adsl as p where p.SAFFL='Y'
                and (p.TRT01A=d._TRTLBL or d._TRTLBL='Total')
                %if &id=T073 %then %do; and p.SEX=c.stratum %end;
                %if &id=T075 %then %do; and p.AGEGR1=c.stratum %end;
            );
    quit;
    %guard(Checking &id subject maximum grades);
%mend;

%macro measure_wide_checks;
    %local params i offset col;
    %let offset=6;
    %if &id=L034 %then %do; %let params=HEIGHT WEIGHT BMI BSA; %let offset=3; %end;
    %else %if &id=L055 %then %let params=SYSBP DIABP MAP PULSE;
    %else %let params=WEIGHT BMI BSA TEMP;
    data _tlf_unpivot;
        length PARAMCD $8 result $256;
        set qc.&id.print;
        rowkey=input(C3,best32.);
        %do i=1 %to 4;
            %let col=%eval(&offset+&i);
            PARAMCD="%scan(&params,&i)"; result=C&col;
            if result ne '[No record]' then output;
        %end;
        keep C1 C2 rowkey PARAMCD result;
    run;
    proc sql noprint;
        create table _tlf_qwide as
        select a.USUBJID,a.qarm,a.PARAMCD,a.AVAL,k.rowkey
        from _tlf_ref3 as a inner join _tlf_tag as k on a.USUBJID=k.USUBJID and a.ASEQ=k.ASEQ;
        select count(*) into :expected trimmed from
          (select distinct USUBJID,rowkey from _tlf_qwide);
        insert into _tlf_report_checks
            select "&id",'Unpivoted value / subject / key mismatches',count(*),0
            from _tlf_qwide as r full join _tlf_unpivot as u on r.USUBJID=u.C2 and r.rowkey=u.rowkey
              and r.PARAMCD=u.PARAMCD
            where missing(r.USUBJID) or missing(u.C2) or r.qarm ne u.C1
               or u.result ne ifc(missing(r.AVAL),'[Missing]',strip(put(r.AVAL,best16.)));
        %if &id=L034 %then %do;
            insert into _tlf_report_checks select 'L034','Baseline subjects',count(distinct C2),254 from qc.L034print;
        %end;
        %else %do;
            insert into _tlf_report_checks
                select "&id",'Rows with inconsistent date / visit / time point',count(*),0
                from _tlf_tag as t inner join _tlf_ref3 as a on t.USUBJID=a.USUBJID and t.rowkey=a.ASEQ
                where t.ADT ne a.ADT or t.AVISIT ne a.AVISIT or t.ATPT ne a.ATPT
                   or t.VISITNUM ne a.VISITNUM or t.VISIT ne a.VISIT;
        %end;
    quit;
%mend;

%macro measure_output_checks;
    %local expected cols;
    %if &kind=LISTING %then %do;
        %if &id=L034 or &id=L055 or &id=L056 %then %do; %measure_wide_checks; %end;
        %else %do;
            proc sql noprint;
                select count(*) into :expected trimmed from _tlf_ref3;
                insert into _tlf_report_checks
                    select "&id",'Listing key / treatment / content mismatches',count(*),0
                    from _tlf_ref3 as r full join qc.&id.print as l
                      on r.USUBJID=l.C2 and r.ASEQ=input(l.C3,best32.)
                    where missing(r.USUBJID) or missing(l.C2) or r.qarm ne l.C1
                    %if &domain=ADLB %then %do;
                        or l.C4 ne r.AVISIT or l.C5 ne coalescec(r.DTYPE,'-')
                        %if &id=L047 %then %do;
                            or l.C7 ne r.PARAMCD or l.C10 ne ifc(missing(r.R2ANRHI),'[Missing]',strip(put(r.R2ANRHI,best12.)))
                        %end;
                        %else %do;
                            or l.C6 ne r.PARAMCD or l.C10 ne coalescec(r.ANRIND,'[Missing]')
                            %if &id=L022 or &id=L024 %then %do; or l.C9 ne coalescec(r.BNRIND,'[Missing]') %end;
                            %else %do; or (not missing(r.AVALC) and l.C8 ne r.AVALC) %end;
                        %end;
                    %end;
                    %else %if &domain=ADAB %then %do;
                        or l.C7 ne r.PARAMCD or l.C10 ne coalescec(r.AVALC,'[Missing]')
                        or l.C9 ne ifc(missing(r.AVAL),'[Missing]',strip(put(r.AVAL,best16.)))
                    %end;
                    %else %if &domain=ADPC %then %do;
                        or l.C4 ne r.PCSPEC or l.C6 ne r.ATPT or l.C7 ne r.PCDTC
                        or l.C8 ne catx(' ',r.PCORRES,r.PCORRESU) or l.C11 ne strip(put(r.ALLOQ,best16.))
                    %end;
                    %else %if &id=L019 %then %do;
                        or l.C8 ne r.PARAMCD or l.C9 ne coalescec(r.EGORRES,'[Missing]')
                    %end;
                    %else %if &id=L020 or &id=L025 %then %do;
                        or l.C7 ne ifc(missing(r.AVAL),'[Missing]',strip(put(r.AVAL,best16.)))
                    %end;
                    %else %do;
                        or l.C6 ne r.ATPT or l.C7 ne r.PARAMCD
                        or l.C8 ne ifc(missing(r.AVAL),'[Missing]',strip(put(r.AVAL,best16.)))
                    %end;
                    ;
            quit;
        %end;
        proc sql;
            insert into _tlf_report_checks select "&id",'Printable records',count(*),&expected from qc.&id.print;
            insert into _tlf_report_checks select "&id",'Distinct detail rows in PROC REPORT',count(distinct ROWNUM),&expected
                from qc.&id.report where missing(_BREAK_);
        quit;
    %end;
    %else %do;
        %let cols=4;
        %if &id=T034 or &id=T035 %then %let cols=2;
        %nobs(qc.&id.print,expected);
        proc sql;
            insert into _tlf_report_checks select "&id",'Column count',count(distinct COLID),&cols from qc.&id.cells;
            insert into _tlf_report_checks select "&id",'Detail row count in PROC REPORT',count(*),&expected
                from qc.&id.report where missing(_BREAK_) and not missing(TXTVar);
            insert into _tlf_report_checks select "&id",'Invalid display cells',count(*),0 from qc.&id.cells
                where missing(TXTVar) or index(VALUE,'***')>0;
            %if &program ne t_bds_numeric %then %do;
                insert into _tlf_report_checks select "&id",'Printed count and percent mismatches',count(*),0
                    from qc.&id.counts as r left join qc.&id.cells as c
                    on c.SOCN=r.SOCN and c.ROWNUM=r.ROWNUM and c.COLID=r.COLID
                    where c.VALUE ne case
                    %if &id=T073 or &id=T075 %then %do;
                          when r.denom=0 then '0/0 (NE)'
                          else catx(' ',cats(r.n,'/',r.denom),cats('(',put(round(100*r.n/r.denom,0.1),6.1),'%)'))
                    %end;
                    %else %do;
                          when r.ROWNUM=0 then strip(put(r.n,best12.))
                          when r.denom=0 then '0 (NE)'
                          else catx(' ',put(r.n,best12.),cats('(',put(round(100*r.n/r.denom,0.1),6.1),'%)'))
                    %end;
                    end;
            %end;
        quit;
    %end;
    %guard(Checking &id final output);
%mend;

%macro t121_checks;
    proc sql;
        create table _tlf_q121 as
        select STUDYID,USUBJID,PARAMCD,qarm,PPTEST,AVALU,min(AVAL) as AVAL,
               max(AVAL) as upper_value,count(*) as copies,count(AVAL) as present
        from _tlf_ref3 group by STUDYID,USUBJID,PARAMCD,qarm,PPTEST,AVALU;
        insert into _tlf_report_checks
            select 'T121','Unexpected source multiplicity or divergent values',count(*),0
            from _tlf_q121 where copies ne (case when PARAMCD='AUCLST' then 1 else 4 end)
               or present ne copies or AVAL ne upper_value;
        insert into _tlf_report_checks
            select 'T121','Distinct subject-parameter values',count(*),504 from qc.T121analysis;
        insert into _tlf_report_checks
            select 'T121','Subjects contributing all three parameters',count(*),168 from
              (select STUDYID,USUBJID from qc.T121analysis group by STUDYID,USUBJID
               having count(distinct PARAMCD)=3 and count(*)=3);
        insert into _tlf_report_checks
            select 'T121','Deduplicated key / arm / unit / value mismatches',count(*),0
            from _tlf_q121 as q full join qc.T121analysis as a
              on a.STUDYID=q.STUDYID and a.USUBJID=q.USUBJID and a.PARAMCD=q.PARAMCD
            where missing(a.USUBJID) or missing(q.USUBJID) or a._TRTLBL ne q.qarm
               or a.AVALU ne q.AVALU or a.AVAL ne q.AVAL or a.PPTEST ne q.PPTEST;
        insert into _tlf_report_checks
            select 'T121','Subject counts by actual treatment and total',count(*),12
            from qc.T121stats where nm=0 and n=case _TRTLBL
                when 'Placebo' then 0 when 'Xanomeline High Dose' then 72
                when 'Xanomeline Low Dose' then 96 when 'Total' then 168 else -1 end;
    quit;
    %guard(Checking T121 against the original ADPP rows);
%mend;

%macro measure_stat_checks;
    %if &id=T121 %then %do; %t121_checks; %end;
    data _tlf_qread;
        length measure $300 period $80;
        %if &id=T121 %then %do; set _tlf_q121; %end;
        %else %do; set _tlf_ref3; %end;
        period='Overall';
        %if &id=T004 %then %do; measure=catx(' / ',PARAM,BASETYPE,ATPT); %end;
        %else %if &domain=ADVS or &domain=ADEG %then %do;
            measure=catx(' / ',PARAM,ATPT); period=AVISIT;
            %if &id=T064 %then %do; if ABLFL='Y' then period='Baseline'; %end;
        %end;
        %else %if &id=T121 %then %do; measure=catx(' / ',PARAMCD,PPTEST,AVALU); %end;
        %else %if &domain=ADPP %then %do; measure=catx(' / ',PARAMCD,PPTEST,AVALU,PPSPEC,AVISIT,PPCAT,PARCAT1); %end;
        %else %if &domain=ADPC %then %do; measure=catx(' / ',PCSPEC,AVISIT,AVALU); period=ATPT; %end;
        %else %if &id=T113 or &id=T114 %then %do; measure=catx(' / ',PARAMCD,'Weeks'); %end;
        %else %do;
            period=AVISIT; measure=catx(' / ','Binding titer',coalescec(DTYPE,'No DTYPE'));
            %if &id=T126 %then %do; measure=catx(' / ',measure,cats('Sex:',qsex)); %end;
            %if &id=T127 %then %do; measure=catx(' / ',measure,cats('Age:',qage)); %end;
        %end;
        series=1; x=AVAL; output;
        %if &id=T034 or &id=T035 %then %do; series=2; x=CHG; output; %end;
        keep qarm measure period series x USUBJID;
    run;
    proc sql;
        create table _tlf_res as
        select d.COLID,r.measure,r.period,r.series,count(r.x) as n,count(*)-count(r.x) as nm,
            count(distinct r.USUBJID) as subjects,avg(r.x) as av,std(r.x) as sd,min(r.x) as lo,max(r.x) as hi
        from _tlf_qread as r inner join qc.Denominators as d on d._TRTLBL=r.qarm or d._TRTLBL='Total'
        group by d.COLID,r.measure,r.period,r.series;
        insert into _tlf_report_checks
            select "&id",'Per-arm N / missing / mean / SD / range mismatches',count(*),0
            from _tlf_res as r full join qc.&id.stats as s on r.COLID=s.armid and r.measure=s.measure
              and r.series=s.series and r.period=s.period
            where coalesce(r.n,0) ne s.n or coalesce(r.nm,0) ne s.nm or coalesce(r.subjects,0) ne s.n+s.nm
               or missing(r.av) ne missing(s.av) or missing(r.sd) ne missing(s.sd)
               /* Compare only estimable pairs; a one-sided missing value already fails above. */
               or case when nmiss(r.av,s.av)=0 then abs(r.av-s.av) else 0 end > 1e-7
               or case when nmiss(r.sd,s.sd)=0 then abs(r.sd-s.sd) else 0 end > 1e-7
               or r.lo ne s.lo or r.hi ne s.hi;
        %if &id=T113 or &id=T114 or &id=T119 or &id=T126 or &id=T127 %then %do;
            insert into _tlf_report_checks
                select "&id",'Known overall values',sum(n),
                    %if &id=T113 or &id=T114 %then %do; 49 %end; %else %do; 242 %end;
                from qc.&id.stats where armid=&_NCOL;
        %end;
    quit;
    proc sort data=_tlf_qread; by measure period series; run;
    proc univariate data=_tlf_qread(where=(not missing(x))) noprint pctldef=5;
        by measure period series;
        var x;
        output out=_tlf_quant q1=q1 median=med q3=q3;
    run;
    proc sql;
        insert into _tlf_report_checks
            select "&id",'Pooled median and quartile mismatches',count(*),0
            from _tlf_quant as r full join (select * from qc.&id.stats where armid=&_NCOL and n>0) as s
              on r.measure=s.measure and r.period=s.period and r.series=s.series
            where missing(s.measure) or missing(r.measure) or r.q1 ne s.q1 or r.q3 ne s.q3 or r.med ne s.med;
    quit;
    %guard(Checking &id statistics);
%mend;

%macro measure_numeric_grid_checks;
    %local series_count;
    %nobs(qc.&id.stats,series_count);
    proc sql;
        insert into _tlf_report_checks
            select "&id",'Numeric cells per series',count(*),7*&series_count
            from _tlf_cells;
        insert into _tlf_report_checks
            select "&id",'Incomplete statistic groups',count(*),0 from
              (select SOCN,COLID,count(distinct ROWNUM) as rows_seen from _tlf_cells
               group by SOCN,COLID having calculated rows_seen ne 7);
        %if &layout=CHANGE %then %do;
            insert into _tlf_report_checks
                select "&id",'Observed and change columns without a pair',count(*),0 from
                (select SOCN,ROWNUM,count(distinct COLID) as columns_seen from _tlf_cells
                 group by SOCN,ROWNUM having calculated columns_seen ne 2);
        %end;
        %else %if &layout=AXIS %then %do;
            insert into _tlf_report_checks
                select "&id",'Time point labels or slot mismatches',count(*),0 from
                (select VALUE,COLID,count(*) as copies from _tlf_cells where ROWNUM=0 group by VALUE,COLID) as c
                full join
                (select period,pos,count(*) as copies from qc.&id.stats group by period,pos) as s
                on c.VALUE=s.period and c.COLID=s.pos where c.copies ne s.copies;
        %end;
    quit;
    %guard(Checking &id numeric layout);
%mend;
