/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : pharmaverse_style.sas
 Purpose   : Define the ODS template, native titles and footnotes
**************************************************************************/
%macro output_style;
    %global _LineIndent1 Bodytitle1 Bodytitle2;
    %let _LineIndent1=%str(  );
    ods path (prepend) work.templat(update);
    proc template;
        define style pharmaverse_style;
            parent=Styles.Default;
            replace fonts /
                'TitleFont2'        = ("Courier New", 9 pt, normal)
                'TitleFont'         = ("Courier New", 9 pt, normal)
                'StrongFont'        = ("Courier New", 9 pt, normal)
                'EmphasisFont'      = ("Courier New", 9 pt, bold)
                'FixedEmphasisFont' = ("Courier New", 9 pt, bold)
                'FixedStrongFont'   = ("Courier New", 9 pt, normal)
                'FixedHeadingFont'  = ("Courier New", 9 pt, normal)
                'BatchFixedFont'    = ("Courier New", 9 pt, normal)
                'FixedFont'         = ("Courier New", 9 pt, normal)
                'headingEmphasisFont' = ("Courier New", 9 pt, normal)
                'headingFont'       = ("Courier New", 9 pt, normal)
                'docFont'           = ("Courier New", 9 pt, normal)
                'footFont'          = ("Courier New", 9 pt, normal);
            style SystemTitle from TitlesAndFooters /
                protectspecialchars=off foreground=black asis=on font=Fonts('TitleFont');
            replace Output from Container /
                frame=void rules=none background=_undef_ frameborder=off;
            replace color_list /
                'link'=blue 'bgH'=white 'fg'=cx000000 'bg'=cxFFFFFF;
            replace colors /
                'headerfgemph'=color_list('fg')   'headerbgemph'=color_list('bg')
                'headerfgstrong'=color_list('fg') 'headerbgstrong'=color_list('bg')
                'headerfg'=color_list('fg')       'headerbg'=color_list('bg')
                'datafgemph'=color_list('fg')     'databgemph'=color_list('bg')
                'datafgstrong'=color_list('fg')   'databgstrong'=color_list('bg')
                'datafg'=color_list('fg')         'databg'=color_list('bg')
                'batchfg'=color_list('fg')        'batchbg'=color_list('bg')
                'tableborder'=color_list('fg')    'tablebg'=color_list('bg')
                'notefg'=color_list('fg')         'notebg'=color_list('bg')
                'bylinefg'=color_list('fg')       'bylinebg'=color_list('bg')
                'captionfg'=color_list('fg')      'captionbg'=color_list('bg')
                'proctitlefg'=color_list('fg')    'proctitlebg'=color_list('bg')
                'titlefg'=color_list('fg')        'titlebg'=color_list('bg')
                'systitlefg'=color_list('fg')     'systitlebg'=color_list('bg')
                'Conentryfg'=color_list('fg')     'Confolderfg'=color_list('fg')
                'Contitlefg'=color_list('fg')     'link2'=color_list('fg')
                'link1'=color_list('fg')          'contentfg'=color_list('fg')
                'contentbg'=color_list('bg')      'docfg'=color_list('fg')
                'docbg'=color_list('bg');
            replace Body from Document /
                bottommargin=0.75in topmargin=0.75in rightmargin=0.75in leftmargin=0.75in
                pagebreakhtml=html('PageBreakLine');
            replace SystemFooter from TitlesAndFooters /
                protectspecialchars=off font=Fonts('footFont') just=left
                cellpadding=1 cellspacing=0 asis=on;
            style Data from Data / font=Fonts('docFont');
            style Table from Output /
                background=_undef_ frame=void rules=groups borderwidth=0.75pt
                cellpadding=1 cellspacing=0;
            style Header from Header /
                background=_undef_ frame=below rules=rows font=Fonts('HeadingFont')
                foreground=colors('headerfg') background=colors('headerbg');
            style Rowheader from Rowheader / rules=rows background=_undef_ frame=below;
        end;
    run;
    quit;
%mend;

%macro start_report;
    proc report data=qc.&_id.print out=qc.&_id.report nowd missing list
        split="#" contents="" nocompletecols
        style(report)=[frame=void rules=none bordercolor=black borderwidth=0.5pt]
        style(header)=[protectspecialchars=off just=c background=white
                       bordertopcolor=black bordertopwidth=0.5pt borderbottomwidth=0.5pt]
        style(column)=[rules=groups protectspecialchars=off just=left];
%mend;

%macro RTF_Setup(type=RTF);
    %local i n;
    %guard(Preparing &_id);
    %let n=0;
    %do i=1 %to 15;
        %if %length(%superq(Bodyftnote&i)) %then %let n=%eval(&n+1);
    %end;
    %if &n>8 %then %do;
        %fatal(&_id exceeds the eight analysis footnotes available before source and program.);
    %end;
    options orientation=landscape nonumber nodate nobyline missing=" " formchar='|_---|+|---';
    ods listing close;
    ods escapechar="#";
    %if %upcase(&type) ne RTF %then %do;
        %fatal(This suite is configured for RTF output.);
    %end;
    %if &_kind=TABLE %then %let _OutRTF=&RunDir.&D183Sep.tables&D183Sep.&OutputDSName..rtf;
    %else %let _OutRTF=&RunDir.&D183Sep.listings&D183Sep.&OutputDSName..rtf;
    %if %sysfunc(fileexist(&_OutRTF.)) %then %do;
        %fatal(Refusing to overwrite &_OutRTF);
    %end;
    ods rtf file="&_OutRTF." style=pharmaverse_style;
    title; footnote;
    title1 j=l "&Customer.";
    title2 j=l "PROTOCOL: &ProtNum.";
    title3 j=c "%sysfunc(propcase(&_kind)) %substr(&_id,2)";
    title4 j=c "%superq(Bodytitle1)";
    title5 j=c "%superq(Bodytitle2)";
    %let n=0;
    %do i=1 %to 15;
        %if %length(%superq(Bodyftnote&i)) %then %do;
            %let n=%eval(&n+1);
            footnote&n j=l "%superq(Bodyftnote&i)";
        %end;
    %end;
    footnote%eval(&n+1) j=l "Source: &SourceText.";
    footnote%eval(&n+2) j=l "Program: &OutputPROGName..sas, %sysfunc(date(),date9.) at %sysfunc(time(),time5.)"
                         j=r "Page #{thispage} of #{lastpage}";
%mend;

%macro Close_RTF;
    ods rtf close;
    ods listing;
    title; footnote;
%mend;
