proc printto log="C:\Users\楊淳茹\OneDrive\桌面\Resume\Linkedin 專案\CDISC\Log\05_tlfs_Table_14.1.1.txt" new;
run;
%include;

/*******************************************************************************
* Program Name : 05_tlfs_Table_14.1.1.sas
* Purpose      : TLFs_Summary of Demographics (ITT Population): 
							Comparisons of baseline characteristics by treatment group
* Author       : Chun-Ju (Ruby) Yang
* Date         : 2026-12-28
* Input        :  ADSL (AGE, AGEGR1, SEX, RACE)
* Output       : Table_14.1.1.rtf
*******************************************************************************/

libname ADAM "C:\Users\楊淳茹\OneDrive\桌面\Resume\Linkedin 專案\CDISC\ADaM";
libname TLF "C:\Users\楊淳茹\OneDrive\桌面\Resume\Linkedin 專案\CDISC\TLF";

	proc freq data=adam.adsl noprint;
	tables SEX*TRT01PN / cmh outpct;
	output out = pvalue cmh;
	run;

%let data=adam.adsl;
%let class=TRT01PN;
%let list=AGEGR1 SEX RACE;
%Macro freq;
data base;
length variable $50 class_th $20 class_type $50 number $20 pct $20 pvalue $20;
if 0; 
run;

%let count_list = %sysfunc(countw(&list.));

%do i=1 %to &count_list.;
	%let x=%scan(&list., &i.);

	proc freq data=&data noprint;
	where ITTFL="Y";
	tables &x /  out=a0_&x;
	run;

	proc freq data=&data noprint;
	tables &x*&class / cmh outpct out=a1_&x;
	run;

	data a0;
	length variable $50;
	set a0_&x;
	variable="&x";
	class_th="All";
	class_type=cats(&x);
	number=put(count, 8.0);
	pct=put(percent, 8.2);
	drop &x count percent;
	run;

	data a1;
	length variable $50;
	set a1_&x;
	variable = "&x";
	if &class=. then delete;
	class_th=cats(&class);
	class_type=cats(&x);
	number=put(count, 8.0);
	pct=put(PCT_COL, 8.2);
	drop &x count PCT_COL PERCENT PCT_ROW &class;
	run;

	data a0_1;
	length variable $50;
	set a0 a1;
	run;

	proc freq data=&data noprint;
	tables &x*&class / cmh outpct;
	output out = a2_&x._pvalue cmh;
	run;

	data a2_pvalue;
	length variable $50;
	set a2_&x._pvalue(keep= n P_CMHGA);
	variable="&x";
	class_th="All";
	class_type="All";
	number=put(n, 8.0);
	drop &x n;
	run;

	data a3;
	retain variable class_th class_type number pct P_CMHGA;
	set a0_1 a2_pvalue;
	run;

	proc sort data=a3;
	by class_th class_type;
	run;

	data table1_&x;
	length pvalue $20;
	set a3;
	if class_th="All" and class_type="All" then pct_std="100";
	if missing(P_CMHGA) then pvalue="";
	else if P_CMHGA<0.0001 then pvalue="<.0001";
	else do;
		pvalue = strip(put(P_CMHGA, 6.4));
		if substr(pvalue, 1, 1) = "." then pvalue = cats("0", pvalue);
	end;
	drop P_CMHGA;
	run;

	proc append base=base data=table1_&x force;
	run;

%end;

data table1_freq;
set base;
run;

proc datasets lib=work nolist;
delete base a:; 
quit;

%mend;
%freq;


/*排版*/
proc sql noprint;
create table p_ref as
select distinct variable, pvalue as p_all
from table1_freq
where not missing(pvalue)  and class_th = "All" and class_type = "All";
quit;

proc sql;
create table table1_p as
select a.*, coalesce(b.p_all, a.pvalue) as pvalue_all
from table1_freq as a left join p_ref as b on a.variable = b.variable;
quit;


data table1_formatted;
set table1_p;
length label $50 val $40;
if variable="AGEGR1" and class_type="All"  then do; ord = 1; label = "Age Group, n (%)"; val = strip(number); output; end;
else if variable="AGEGR1" and class_type="<55 Years" then do; ord = 2; label = "^{unicode 00A0}<55 Years"; val =  cat(strip(number), " (", strip(pct), ")"); output; end;
else if variable="AGEGR1" and class_type=">=55 Years"  then do; ord = 3; label = "^{unicode 00A0}>=55 Years"; val = cat(strip(number), " (", strip(pct), ")"); output; end;
else if variable="SEX" and class_type="All"  then do; ord = 4; label = "Sex, n (%)"; val = strip(number); output; end;
else if variable="SEX" and class_type="M" then do; ord = 5; label = "^{unicode 00A0}Male"; val = cat(strip(number), " (", strip(pct), ")"); output; end;
else if variable="SEX" and class_type="F" then do; ord = 6; label = "^{unicode 00A0}Female"; val = cat(strip(number), " (", strip(pct), ")"); output; end;
else if variable="SEX" and class_type="U" then do; ord = 7; label = "^{unicode 00A0}Unknown"; val = cat(strip(number), " (", strip(pct), ")"); output; end;
else if variable="RACE" and class_type="All"  then do; ord = 8; label = "Race, n (%)"; val = strip(number); output; end;
else if variable="RACE" and class_type="White" then do; ord = 9; label = "^{unicode 00A0}White"; val = cat(strip(number), " (", strip(pct), ")"); output; end;
else if variable="RACE" and class_type="Black or African American" then do; ord = 10; label = "^{unicode 00A0}Black or African American"; val = cat(strip(number), " (", strip(pct), ")"); output; end;
else if variable="RACE" and class_type="Asian" then do; ord = 11; label = "^{unicode 00A0}Asian"; val = cat(strip(number), " (", strip(pct), ")"); output; end;
if missing(ord) then delete;
drop number_mean pct_std class_type;
run;

proc sort data=table1_formatted out=table1_formatted_1;
by ord label class_th;run;

proc transpose data=table1_formatted_1 out=table1_transposed (drop=_NAME_) prefix=trt_;
    by ord label;
    id class_th;
    var val;
run;

proc sql;
create table table1_trans1 as 
select a.*, b.pvalue_all from table1_transposed as a left join (select distinct ord, pvalue_all from table1_formatted_1) as b
on a.ord=b.ord and index(a.label, "^{unicode 00A0}")=0;
quit;

data tlf.table14_1_1;
set work.table1_trans1;run;

/*匯出到word*/
proc freq data=adam.adsl;
table TRT01PN TRT01P;
run;

TITLE; 
FOOTNOTE;

options nodate nonumber missing=' ' orientation=portrait;
ods escapechar='^';
ods rtf file="C:\Users\楊淳茹\OneDrive\桌面\Resume\Linkedin 專案\CDISC\TLF\Table_14.1.1.rtf" style=Journal;

ods text='^S={font_face="Times New Roman" font_size=11pt fontweight=bold}Table 14.1.1. Summary of Demographics (ITT Population).';
ods text=' ';

proc report data=tlf.table14_1_1 headskip split='|'
style(report)={width=100% cellpadding=2pt cellspacing=0pt rules=groups frame=hsides}
style(header)={font_face="Times New Roman" font_size=9pt fontweight=bold}
style(column)={font_face="Times New Roman" font_size=8.5pt};
column ord label trt_all trt_0 trt_1 pvalue_all;
define ord  / order noprint;
define label / "Parameter / Category" style(column)={just=left   cellwidth=2.5in};
define trt_all / "All|n = 60" style(column)={just=center cellwidth=1.1in};
define trt_0 / " Placebo|n = 29" style(column)={just=center cellwidth=1.1in};
define trt_1 / "Analgezia HCL 30 mg|n = 31" style(column)={just=center cellwidth=1.1in};
define pvalue_all / "|P-value" style(column)={just=center cellwidth=0.9in};
run;

ods text=' ';
ods text='^S={font_face="Times New Roman" font_size=8pt}Population: Intent-to-Treat (ITT) population (ITTFL = "Y").';
ods text='^S={font_face="Times New Roman" font_size=8pt}Cochran-Mantel-Haenszel (CMH) general association test.';

/*關閉 ODS RTF 輸出 */
ods rtf close;

;
proc printto log=unclear;
run;
