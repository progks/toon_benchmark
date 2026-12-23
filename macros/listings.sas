/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : listings.sas
 Purpose   : Define columns, paginate and render listings
**************************************************************************/
%macro Listing_Layout(n=);
    %local i;
    %let _NLIST=&n;
    %let _LCOLS=;
    %do i=1 %to &n;
        %let _LCOLS=&_LCOLS C&i;
        %global LHead&i LWidth&i LAlign&i;
    %end;
%mend;

%macro LCol(i=,head=,width=,align=l);
    %let LHead&i=&head;
    /* Reserve 2% for ODS cell spacing and rounding to avoid horizontal panels. */
    %let LWidth&i=%sysevalf(&width*0.98);
    %let LAlign&i=&align;
%mend;

%macro Page_Listing;
    %local i;
    proc sort data=_tlf_list; by TRTORD USUBJID ROWNUM; run;
    data _tlf_lpagein;
        set _tlf_list;
        _ROWCOST=1;
        /* Allow for cell padding within 9.5 inches at 9 pt Courier New. */
        %do i=1 %to &_NLIST.;
            _CHARS=max(3,floor(120*&&LWidth&i./100)-1);
            _ROWCOST=max(_ROWCOST,ceil(lengthn(C&i.)/_CHARS));
        %end;
        drop _CHARS;
    run;
    proc sql;
        create table _tlf_lcost as
        select TRTORD,USUBJID,sum(_ROWCOST)+1 as GRPCOST
        from _tlf_lpagein group by TRTORD,USUBJID;
    quit;
    proc sort data=_tlf_lcost; by TRTORD USUBJID; run;
    data _tlf_final;
        retain PAGE_VAL 1 _used 0;
        merge _tlf_lpagein(in=a) _tlf_lcost;
        by TRTORD USUBJID;
        if a;
        if first.USUBJID then do;
            if _used>0 and _used+GRPCOST>&ListingLines. then do;
                PAGE_VAL+1; _used=0;
            end;
            _used+1;
        end;
        if _used+_ROWCOST>&ListingLines. then do;
            PAGE_VAL+1; _used=1;
        end;
        if _used+_ROWCOST>&ListingLines. then do;
            call symputx('_ok',0,'G');
            call symputx('_reason','Listing record exceeds page budget - no text was truncated','G');
            stop;
        end;
        output;
        _used+_ROWCOST;
        keep PAGE_VAL TRTORD USUBJID ROWNUM &_LCOLS.;
    run;
%mend;

%macro listing_contentsetting;
    %local i;
    column PAGE_VAL TRTORD C1 C2 ROWNUM
        %do i=3 %to &_NLIST.; C&i %end; ;
    define PAGE_VAL / order order=internal noprint;
    define TRTORD / order order=internal noprint;
    define C1 / order order=internal "&LHead1."
        style(header)=[just=l asis=on borderbottomcolor=black borderbottomwidth=0.5pt]
        style(column)=[just=l cellwidth=&LWidth1.% asis=on];
    define C2 / order order=internal "&LHead2."
        style(header)=[just=l asis=on borderbottomcolor=black borderbottomwidth=0.5pt]
        style(column)=[just=l cellwidth=&LWidth2.% asis=on];
    define ROWNUM / order order=internal noprint;
    %do i=3 %to &_NLIST.;
        define C&i / display "&&LHead&i."
            style(header)=[borderbottomcolor=black borderbottomwidth=0.5pt]
            style(column)=[just=&&LAlign&i. cellwidth=&&LWidth&i.% asis=on];
    %end;
%mend;

%macro Finish_Listing;
    %local nr rc i;
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    %nobs(_tlf_list,nr);
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    %if &nr=0 %then %do;
        %let _empty=1;
        data _tlf_list;
            length &_LCOLS. $2000 USUBJID $200 TRTORD ROWNUM 8;
            TRTORD=0; ROWNUM=1; USUBJID=' ';
            C1='No qualifying records';
            %do i=2 %to &_NLIST.; C&i=' '; %end;
            output;
        run;
    %end;
    data qc.&_id.cells; set _tlf_list; run;
    %Page_Listing;
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    data qc.&_id.print; set _tlf_final; run;
    %RTF_Setup(type=RTF);
    %start_report;
        %listing_contentsetting;
        compute before C2;
            line @1 ' ';
        endcomp;
        compute after PAGE_VAL / style=[bordertopcolor=black bordertopwidth=0.5pt];
            line @1 ' ';
        endcomp;
        break after PAGE_VAL / page;
    run;
    %let rc=&syserr;
    %Close_RTF;
    %if &rc>4 or not %sysfunc(fileexist(&_OutRTF.)) %then %do;
        %let _reason=RTF missing or PROC REPORT returned SAS error status &rc; %mark(FAILED);
    %end;
    %else %if &_empty %then %do;
        %let _reason=No qualifying records - explicit no-data listing; %mark(GENERATED-EMPTY);
    %end;
    %else %do;
        %let _reason=All &nr selected records listed - no row cap or sampling;
        %mark(GENERATED);
    %end;
%mend;
