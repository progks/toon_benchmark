/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_vs.sas
 Purpose   : Summarize baseline anthropometry
 Input     : ADSL, ADVS
 Output    : RTF and QC datasets
**************************************************************************/
%macro T003;
    %local bad _tlf_params;
    %begin(id=T003,stem=T003-Baseline-Anthropometry,
        title=Baseline Anthropometric Measurements,source=ADSL and ADVS);
    %check(ds=adam.advs,chars=STUDYID USUBJID ABLFL PARAMCD PARAM BASETYPE ATPT VSSTRESU,nums=AVAL);
    %check_link(ds=adam.advs);
    %flagcheck(ds=adam.advs,var=ABLFL);
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    %join_pop(ds=adam.advs,out=_tlf_bdsall);
    data qc.T003selection;
        set _tlf_bdsall;
        if upcase(strip(ABLFL))='Y';
        select (PARAMCD);
            when ('HEIGHT') SOCN=1;
            when ('WEIGHT') SOCN=2;
            when ('BMI')    SOCN=3;
            when ('BSA')    SOCN=4;
            otherwise delete;
        end;
    run;
    proc sql noprint;
        select count(*) into :bad trimmed from
          (select PARAMCD,count(*) as nr from qc.T003selection
           group by PARAMCD having count(distinct PARAM) ne 1 or count(PARAM) ne count(*)
             or count(distinct BASETYPE)>1 or count(distinct ATPT)>1 or count(distinct VSSTRESU)>1);
        select count(distinct PARAMCD) into :_tlf_params trimmed from qc.T003selection
            where not missing(PARAM);
    quit;
    %if &bad ne 0 or &_tlf_params ne 4 %then %do;
        %let _reason=Expected four baseline parameters with one label and unit stratum each;
        %mark(BLOCKED); %return;
    %end;
    data _tlf_values;
        length GROUPLABEL $1000;
        set qc.T003selection;
        GROUPLABEL=PARAM;
        COLID=_TRTID;
        ANALVAL=AVAL;
        keep STUDYID USUBJID SOCN GROUPLABEL COLID ANALVAL;
    run;
    %Continuous(suffix=stats);
    %let RowLabel=Parameter / Statistic;
    %let SpanLabel=Baseline Summary Statistics;
    %let Bodyftnote1=%str(N = Safety subjects in each actual treatment group. n = Subjects with nonmissing AVAL.);
    %let Bodyftnote2=%str(Baseline uses ADVS.ABLFL = Y regardless of visit label. Units are from PARAM.);
    %let Bodyftnote3=%str(BMI = Body mass index. BSA = Body surface area. SD = Sample standard deviation. NE = Not estimable.);
    %Finish_Table;
%mend;
