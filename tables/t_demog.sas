/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_demog.sas
 Purpose   : Summarize demographics by analysis population
 Input     : ADSL
 Output    : RTF and QC datasets
**************************************************************************/
%macro T001;
    %begin(id=T001,stem=T001-Demographics,title=Demographics,source=ADSL);
    %check(ds=adam.adsl,chars=SEX RACE ETHNIC AGEU,nums=AGE);
    %if not &_ok %then %do; %mark(SKIPPED); %return; %end;
    %let Bodyftnote1=%str(N = All safety subjects in the actual treatment group; Total pools the groups.);
    %demog_summary(pop=_tlf_pop,den=_tlf_den);
    %Finish_Table;
%mend;

%macro T002;
    %adsl_table(id=T002,stem=Randomized-Demographics,title=Demographics by Planned Treatment,
        population=Randomized Subjects,filter=not missing(RANDDT),arm=TRT01P,
        chars=SEX RACE ETHNIC AGEU,nums=AGE RANDDT,build=adsl_demog);
%mend;

%macro T005;
    %adsl_table(id=T005,stem=Screen-Failure-Demographics,title=Demographics of Screen Failures,
        population=Screen Failures,filter=ARM='Screen Failure',
        chars=SEX RACE ETHNIC AGEU ARM,nums=AGE,build=adsl_demog);
%mend;

%macro adsl_demog;
    %if &_id=T002 %then %let Bodyftnote5=Randomization requires a recorded RANDDT.;
    %else %let Bodyftnote5=Screen failure is defined by ARM = Screen Failure.;
    %demog_summary(pop=&pop,den=&den);
%mend;

%macro demog_summary(pop=,den=);
    %local bad;
    proc sql noprint;
        select count(*) into :bad trimmed from &pop
        where not missing(AGE) and upcase(strip(AGEU)) ne 'YEARS';
    quit;
    %if &bad>0 %then %do;
        %let _reason=AGE has populated values whose AGEU is not YEARS;
        %let _ok=0; %return;
    %end;
    data _tlf_values;
        length GROUPLABEL $1000;
        set &pop(keep=STUDYID USUBJID _TRTID AGE);
        SOCN=1; GROUPLABEL='Age (years)'; COLID=_TRTID; ANALVAL=AGE;
        keep STUDYID USUBJID SOCN GROUPLABEL COLID ANALVAL;
    run;
    %Continuous(suffix=age,den=&den);
    %if &_ok %then %do; %Cat_Component(var=SEX,group=2,label=Sex,suffix=sex,pop=&pop,den=&den); %end;
    %if &_ok %then %do; %Cat_Component(var=RACE,group=3,label=Race,suffix=race,pop=&pop,den=&den); %end;
    %if &_ok %then %do; %Cat_Component(var=ETHNIC,group=4,label=Ethnicity,suffix=ethnic,pop=&pop,den=&den); %end;
    %let RowLabel=Characteristic / Statistic;
    %let SpanLabel=Summary statistics / No. of subjects (%);
    %let Bodyftnote2=%str(Continuous n excludes missing age; categorical percentages use the column N and include a missing category.);
    %let Bodyftnote3=%str(Mean and sample SD; median; Q1 and Q3; minimum and maximum. NE = Not estimable.);
    %let Bodyftnote4=%str(Reported categories are displayed as stored; no sponsor-specific recoding is applied.);
%mend;
