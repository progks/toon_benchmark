/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_ae_grades.sas
 Purpose   : Calculate worst severity independently at each reporting level
 Input     : ADSL, ADAE
 Output    : RTF and QC datasets
**************************************************************************/
%macro measure_t_ae_grades;
    %local title rule;
    %let rule=TRTEMFL='Y';
    %if &id=T072 %then %let title=Highest TEAE Severity by System Organ Class and Preferred Term;
    %else %if &id=T073 %then %let title=Highest TEAE Severity within Sex by Class and Term;
    %else %if &id=T074 %then %do;
        %let title=Highest Severity of Possibly or Probably Related TEAEs by Class and Term;
        %let rule=&rule and AEREL in ('POSSIBLE','PROBABLE');
    %end;
    %else %let title=Highest TEAE Severity within Age Group by Class and Term;
    %measure_begin(TEAE-Grades,&title,filter=&rule);
    data _tlf_levels;
        length stratum $20 soc pt $100;
        set _tlf_sel;
        %if &id=T073 %then %do; stratum=_sex; %end;
        %else %if &id=T075 %then %do; stratum=_ageg; %end;
        %else %do; stratum='All'; %end;
        select (AESEV);
            when ('SEVERE') grade=3;
            when ('MODERATE') grade=2;
            when ('MILD') grade=1;
            when (' ') grade=0;
            otherwise do; putlog 'ERROR: Unsupported AESEV ' AESEV=; abort cancel; end;
        end;
        soc=' '; pt=' '; output;
        soc=coalescec(AEBODSYS,'[Missing SOC]'); output;
        pt=coalescec(AEDECOD,'[Missing PT]'); output;
    run;
    proc sort data=_tlf_levels; by stratum soc pt USUBJID descending grade; run;
    data _tlf_highest;
        set _tlf_levels;
        by stratum soc pt USUBJID;
        if first.USUBJID;
        do COLID=_TRTID,&_NCOL;
            rank=0; output;
            rank=ifn(grade=0,4,grade); output;
        end;
        keep stratum soc pt USUBJID rank COLID;
    run;
    data _tlf_strata;
        length stratum $20;
        set _tlf_pop;
        %if &id=T073 %then %do; stratum=SEX; %end;
        %else %if &id=T075 %then %do; stratum=AGEGR1; %end;
        %else %do; stratum='All'; %end;
        COLID=_TRTID; output; COLID=&_NCOL; output;
    run;
    proc sql;
        create table _tlf_aeden as
        select stratum,COLID,count(*) as pop from _tlf_strata group by stratum,COLID;
        create table _tlf_aen as
        select stratum,soc,pt,COLID,rank,count(*) as n from _tlf_highest group by stratum,soc,pt,COLID,rank;
    quit;
    proc sort data=_tlf_levels(keep=stratum soc pt) out=_tlf_groups nodupkey; by stratum soc pt; run;
    data _tlf_map;
        length section $300 item $100;
        set _tlf_groups;
        SOCN=_n_;
        if missing(soc) then section='Any qualifying TEAE';
        else if missing(pt) then section=catx(' ','SOC:',soc);
        else section=catx(' / ',soc,catx(' ','PT:',pt));
        if stratum ne 'All' then section=catx(': ',stratum,section);
        do ROWNUM=0 to 4;
            item=scan('Any|Mild|Moderate|Severe|Unknown',ROWNUM+1,'|'); output;
        end;
    run;
    proc sql;
        create table qc.&id.counts as
        select r.*,d.COLID,coalesce(a.n,0) as n,coalesce(b.pop,0) as denom
        from _tlf_map as r cross join _tlf_den as d
        left join _tlf_aen as a on r.stratum=a.stratum and r.soc=a.soc and r.pt=a.pt
          and r.ROWNUM=a.rank and d.COLID=a.COLID
        left join _tlf_aeden as b on r.stratum=b.stratum and d.COLID=b.COLID;
    quit;
    %guard(Computing &id maximum severity);
    %measure_grade_checks;
    %let RowLabel=Class / Term#  Highest Severity;
    %if &id=T073 %then %let RowLabel=Sex / Class / Term#  Highest Severity;
    %if &id=T075 %then %let RowLabel=Age / Class / Term#  Highest Severity;
    %let SpanLabel=Subjects - n (%);
    %if &id=T073 or &id=T075 %then %do;
        %let SpanLabel=Subjects - n/N (%);
        %let Bodyftnote5=Header N is the full safety arm. Cell N is the safety count within the displayed stratum.;
    %end;
    %let Bodyftnote1=Selection: &rule.. Highest known AESEV per subject independently for Any / SOC / PT. Unknown if all missing.;
    %let Bodyftnote2=Headings count affected subjects. Each severity percentage uses all safety subjects in that treatment stratum.;
    %let Bodyftnote3=SOC = System organ class. PT = Preferred term. The same subject can occur under multiple classes or terms.;
    %measure_finish_counts;
%mend;
