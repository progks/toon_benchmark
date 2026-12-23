/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : l_demog.sas
 Purpose   : List demographics and treatment assignments
 Input     : ADSL
 Output    : RTF and QC datasets
**************************************************************************/
%macro L033;
    %begin(id=L033,kind=LISTING,stem=L033-Demographics,
        title=Demographics and Treatment Assignment,source=ADSL);
    %let Bodytitle2=All ADSL Subjects;
    %check(ds=adam.adsl,chars=SITEID SEX RACE ETHNIC AGEU TRT01P,nums=AGE);
    %if not &_ok %then %do; %mark(SKIPPED); %return; %end;
    %Listing_Layout(n=9);
    %LCol(i=1,head=Actual Treatment,width=16);
    %LCol(i=2,head=Subject Identifier,width=12);
    %LCol(i=3,head=Planned Treatment,width=16);
    %LCol(i=4,head=Site,width=5);
    %LCol(i=5,head=Age / Units,width=9,align=c);
    %LCol(i=6,head=Sex,width=4,align=c);
    %LCol(i=7,head=Race,width=16);
    %LCol(i=8,head=Ethnicity,width=16);
    %LCol(i=9,head=Safety,width=6,align=c);
    proc sort data=adam.adsl(keep=STUDYID USUBJID TRT01A TRT01P SITEID AGE AGEU SEX RACE ETHNIC SAFFL)
        out=qc.L033source;
        by TRT01A USUBJID;
    run;
    data _tlf_list;
        length C1-C9 $2000;
        set qc.L033source;
        by TRT01A USUBJID;
        if first.TRT01A then TRTORD+1;
        ROWNUM=_n_;
        C1=coalescec(strip(TRT01A),'[Missing]'); C2=USUBJID;
        C3=coalescec(strip(TRT01P),'[Missing]'); C4=SITEID;
        if missing(AGE) then C5='[Missing]';
        else C5=catx(' ',strip(put(AGE,best12.)),strip(AGEU));
        C6=coalescec(strip(SEX),'[Missing]');
        C7=coalescec(strip(RACE),'[Missing]');
        C8=coalescec(strip(ETHNIC),'[Missing]');
        C9=SAFFL;
        keep TRTORD USUBJID ROWNUM C1-C9;
    run;
    %let Bodyftnote1=%str(All ADSL subjects including screen failures. Planned / actual treatment uses TRT01P / TRT01A. Safety = SAFFL.);
    %let Bodyftnote2=%str(Age and age units are listed as stored. Missing categories are shown explicitly.);
    %let Bodyftnote3=%str(Screen Failure is a status, not a dose group. Repeated treatment labels may be suppressed within a page.);
    %Finish_Listing;
%mend;
