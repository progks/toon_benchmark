/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : l_disposition.sas
 Purpose   : List subject disposition and milestone dates
 Input     : ADSL
 Output    : RTF and QC datasets
**************************************************************************/
%macro subject_listing(id=,stem=,title=,population=,filter=,fields=,heads=,widths=,note=);
    %local i n field width total first;
    %begin(id=&id,kind=LISTING,stem=&id.-&stem,title=&title,source=ADSL,actual=N);
    %let Bodytitle2=&population;
    %check(ds=adam.adsl,chars=SITEID SAFFL ARM TRT01A TRT01P DTHFL DTHCAUS EOSSTT SEX RACE AGEU
        ETHNIC,nums=AGE RANDDT SCRFDT TRTSDT TRTEDT EOSDT LSTALVDT DTHDT LDDTHELD TRTDURD);
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    %let n=%sysfunc(countw(&fields));
    %let first=%scan(&fields,1);
    %if %scan(&fields,2) ne USUBJID or %sysfunc(countw(%superq(heads),%str(|))) ne &n
        or %sysfunc(countw(&widths)) ne &n %then %do;
        %fatal(&id requires a grouping column followed by USUBJID and matching column definitions.);
    %end;
    %Listing_Layout(n=&n);
    %let total=0;
    %do i=1 %to &n;
        %let width=%scan(&widths,&i);
        %let total=%eval(&total+&width);
        %LCol(i=&i,head=%qscan(%superq(heads),&i,%str(|)),width=&width);
    %end;
    %if &total ne 100 %then %do; %fatal(&id listing widths total &total instead of 100.); %end;
    data _tlf_subjects;
        set adam.adsl;
        %if %length(%superq(filter)) %then %do;
            if &filter;
        %end;
        format RANDDT SCRFDT TRTSDT TRTEDT EOSDT LSTALVDT DTHDT yymmdd10.;
        %if &id=L028 %then %do;
            length dates_present $1;
            dates_present=ifc(nmiss(RANDDT,TRTSDT,TRTEDT)=0,'Y','N');
        %end;
        %else %if &id=L045 %then %do;
            length randomized dosed $1;
            randomized=ifc(missing(RANDDT),'N','Y');
            dosed=ifc(missing(TRTSDT),'N','Y');
        %end;
        %else %if &id=L053 %then %do;
            if nmiss(TRTSDT,RANDDT)=0 then elapsed=TRTSDT-RANDDT;
        %end;
        %else %if &id=L054 %then %do;
            length age_text $40;
            if not missing(AGE) then age_text=catx(' ',put(AGE,best12.),AGEU);
        %end;
        keep &fields;
    run;
    proc sort data=_tlf_subjects out=qc.&id.source;
        by &first USUBJID;
    run;
    data _tlf_list;
        length C1-C&n $2000;
        set qc.&id.source;
        by &first USUBJID;
        if first.&first then TRTORD+1;
        ROWNUM=_n_;
        %do i=1 %to &n;
            %let field=%scan(&fields,&i);
            if missing(&field) then C&i='[Missing]';
            else C&i=strip(vvalue(&field));
        %end;
        keep TRTORD USUBJID ROWNUM &_LCOLS;
    run;
    %guard(Preparing &id subject listing);
    %let Bodyftnote1=&note;
    %let Bodyftnote2=One row per subject. [Missing] denotes a missing value. Repeated first-column values may be suppressed.;
    %Finish_Listing;
%mend;

%macro L016;
    %subject_listing(id=L016,stem=Deaths,title=Reported Deaths and Interval from Last Dose,
        population=Subjects with DTHFL = Y,filter=DTHFL='Y',
        fields=DTHDT USUBJID TRT01A TRTEDT LDDTHELD DTHCAUS,
        heads=Death Date|Subject Identifier|Actual Treatment|Last Dose|Elapsed Days|Cause of Death,
        widths=13 15 20 13 11 28,
        note=Death date and elapsed days use DTHDT and LDDTHELD as supplied. Cause uses DTHCAUS.);
%mend;

%macro L027;
    %subject_listing(id=L027,stem=Outside-Safety,title=Subjects Outside the Safety Set,
        population=Subjects with SAFFL = N,filter=SAFFL='N',
        fields=SITEID USUBJID ARM SAFFL SCRFDT RANDDT TRTSDT,
        heads=Site|Subject Identifier|Arm|Safety|Screen Failure Date|Randomization|First Dose,
        widths=8 16 23 8 15 15 15,
        note=ARM and recorded dates are shown without inferring a reason for exclusion.);
%mend;

%macro L028;
    %subject_listing(id=L028,stem=Key-Dates,title=Safety Membership and Key Date Availability,
        population=All ADSL Subjects,
        fields=SITEID USUBJID SAFFL RANDDT TRTSDT TRTEDT dates_present,
        heads=Site|Subject Identifier|Safety|Randomization|First Dose|Last Dose|All Three Dates Present,
        widths=9 17 9 16 16 16 17,
        note=Dates present = Y if RANDDT and TRTSDT and TRTEDT are all recorded. Absence need not indicate an error.);
%mend;

%macro L035;
    %subject_listing(id=L035,stem=Assignment-Differences,title=Differences Between Planned and Actual Treatment,
        population=Safety Subjects with Different Assignments,
        filter=SAFFL='Y' and not missing(TRT01P) and not missing(TRT01A) and TRT01P ne TRT01A,
        fields=TRT01P USUBJID TRT01A SITEID RANDDT TRTSDT,
        heads=Planned Treatment|Subject Identifier|Actual Treatment|Site|Randomization|First Dose,
        widths=23 16 23 8 15 15,
        note=Both TRT01P and TRT01A must be present and different. This comparison does not classify deviations.);
%mend;

%macro L037;
    %subject_listing(id=L037,stem=Study-Disposition,title=Study Disposition and Treatment Dates,
        population=Safety Set,filter=SAFFL='Y',
        fields=TRT01A USUBJID SITEID TRTSDT TRTEDT TRTDURD EOSSTT EOSDT,
        heads=Actual Treatment|Subject Identifier|Site|First Dose|Last Dose|Duration (days)|Study Status|Study End,
        widths=19 13 6 12 12 10 16 12,
        note=Study status uses EOSSTT. Treatment duration uses TRTDURD without re-derivation.);
%mend;

%macro L038;
    %subject_listing(id=L038,stem=Discontinued-Follow-Up,title=Follow-up of Subjects Who Discontinued the Study,
        population=Subjects with EOSSTT = DISCONTINUED,filter=EOSSTT='DISCONTINUED',
        fields=TRT01A USUBJID SITEID TRTEDT EOSDT LSTALVDT DTHFL,
        heads=Actual Treatment|Subject Identifier|Site|Last Dose|Study End|Last Known Alive|Death Flag,
        widths=21 15 8 14 14 16 12,
        note=Last known alive uses LSTALVDT. Missing DTHFL is not recoded as N.);
%mend;

%macro L045;
    %subject_listing(id=L045,stem=Screening-Pathway,title=Screening and Randomization Pathway by Site,
        population=All ADSL Subjects,
        fields=SITEID USUBJID ARM SCRFDT randomized dosed SAFFL,
        heads=Site|Subject Identifier|Arm|Screen Failure Date|Randomized|Treated|Safety,
        widths=9 17 24 16 13 11 10,
        note=Randomized and treated indicate recorded RANDDT and TRTSDT respectively. Safety uses SAFFL.);
%mend;

%macro L052;
    %subject_listing(id=L052,stem=Randomization,title=Randomization and Treatment Assignment by Site,
        population=Randomized Subjects,filter=not missing(RANDDT),
        fields=SITEID USUBJID RANDDT TRT01P TRT01A TRTSDT,
        heads=Site|Subject Identifier|Randomization|Planned Treatment|Actual Treatment|First Dose,
        widths=8 16 16 22 22 16,
        note=Includes subjects with a recorded RANDDT. Planned and actual assignments use TRT01P and TRT01A.);
%mend;

%macro L053;
    %subject_listing(id=L053,stem=Treatment-Initiation,title=Time from Randomization to First Dose,
        population=Treated Subjects,filter=not missing(TRTSDT),
        fields=TRT01A USUBJID TRT01P RANDDT TRTSDT elapsed,
        heads=Actual Treatment|Subject Identifier|Planned Treatment|Randomization|First Dose|Elapsed Days,
        widths=21 15 21 15 15 13,
        note=Elapsed days = TRTSDT minus RANDDT. Same-day dosing is zero. A missing RANDDT gives a missing interval.);
%mend;

%macro L054;
    %subject_listing(id=L054,stem=Screen-Failures,title=Screen Failure Dates and Demographics,
        population=Screen Failures,filter=ARM='Screen Failure',
        fields=SITEID USUBJID SCRFDT age_text SEX RACE ETHNIC,
        heads=Site|Subject Identifier|Screen Failure Date|Age / Units|Sex|Race|Ethnicity,
        widths=7 14 15 12 6 25 21,
        note=Screen failures use ARM = Screen Failure. SCRFDT is reported as stored. No reason is inferred.);
%mend;
