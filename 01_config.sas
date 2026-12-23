/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : 01_config.sas
 Purpose   : Configure and launch the suite. Submit this file only.
**************************************************************************/

/* Existing absolute directories on the SAS host, without quotes or trailing separators. */
%let CodeDir   = ;
%let AdamDir   = ;
%let OutputDir = ;

/* ALL, one report ID or a space-separated list such as T001 T121 L033. */
%let Only = ALL;

%macro launch_dummy183;
    %global D183Sep;
    %let D183Sep=/;
    %if %upcase(&sysscp)=WIN %then %let D183Sep=\;
    %if not %length(%superq(CodeDir)) or not %length(%superq(AdamDir))
        or not %length(%superq(OutputDir)) %then %do;
        %put ERROR: [Dummy183] Set CodeDir, AdamDir and OutputDir in 01_config.sas.;
        %abort cancel;
    %end;
    %if not %sysfunc(fileexist(&CodeDir.&D183Sep.00_master.sas)) %then %do;
        %put ERROR: [Dummy183] Cannot locate 00_master.sas in %superq(CodeDir).;
        %abort cancel;
    %end;
    %if not %sysfunc(fileexist(&AdamDir)) or not %sysfunc(fileexist(&OutputDir)) %then %do;
        %put ERROR: [Dummy183] AdamDir and OutputDir must exist on the SAS host.;
        %abort cancel;
    %end;
    %put NOTE: [Dummy183] v1.0-rc1 - SAS &sysvlong on &sysscp - %sysfunc(datetime(),datetime20.);
%mend;

%launch_dummy183;
%include "&CodeDir.&D183Sep.00_master.sas";
