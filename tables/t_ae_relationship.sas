/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_ae_relationship.sas
 Purpose   : Summarize adverse event relatedness within analysis strata
 Input     : ADSL, ADAE
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_t_ae_relationship;
    %local panel label;
    %if &id=T046 %then %let label=Reported TEAE Relationship;
    %else %if &id=T047 %then %do; %let panel=SEX; %let label=TEAE Relationship by Sex; %end;
    %else %if &id=T048 %then %do; %let panel=AGEGR1; %let label=TEAE Relationship by Age Group; %end;
    %else %if &id=T049 %then %let label=TEAE Severity within Relationship;
    %else %if &id=T050 %then %let label=TEAE Outcome within Relationship;
    %else %let label=TEAE Relationship within System Organ Class;
    %event_begin(Relationship,&label,filter=TRTEMFL='Y');
    %let RowLabel=Relationship Category;
    %let Bodyftnote1=Relationship uses AEREL as recorded. Missing is distinct from NONE. Subjects may appear in multiple rows.;
    %if &id=T049 %then %do;
        %let RowLabel=Relationship#  Severity;
        %coded_tree(parent=AEREL,term=AESEV);
    %end;
    %else %if &id=T050 %then %do;
        %let RowLabel=Relationship#  Outcome;
        %coded_tree(parent=AEREL,term=AEOUT);
    %end;
    %else %if &id=T051 %then %do;
        %let RowLabel=System Organ Class#  Relationship;
        %coded_tree(parent=AEBODSYS,term=AEREL);
    %end;
    %else %do;
        data _tlf_fact;
            %fact_vars;
            set _tlf_sel;
            %if &id=T047 %then %do; _panel=_sex; %end;
            %if &id=T048 %then %do; _panel=_ageg; %end;
            _section='Any TEAE'; _item=' '; output;
            _item=coalescec(AEREL,'[Missing]'); output;
        run;
        %grouped_counts(panel=&panel);
    %end;
%mend;
