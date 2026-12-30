proc printto log="C:\Users\楊淳茹\OneDrive\桌面\Resume\Linkedin 專案\CDISC\Log\07_tlfs_Table_14.2.1.txt" new;
run;
%include;

/*******************************************************************************
* Program Name : 07_tlfs_Table_14.2.1.sas
* Purpose      : TLFs_Responder Analysis by Visit
* Author       : Chun-Ju (Ruby) Yang
* Date         : 2026-12-30
* Input        :  ADEFF (CRIT1FL)
* Output       : Table_14.2.1.rtf
*******************************************************************************/

libname ADAM "C:\Users\楊淳茹\OneDrive\桌面\Resume\Linkedin 專案\CDISC\ADaM";
libname TLF "C:\Users\楊淳茹\OneDrive\桌面\Resume\Linkedin 專案\CDISC\TLF";

proc sort data=ADAM.ADEFF out=work.adeff_sort;
by CRIT1 AVISITN TRTPN USUBJID;
run;

proc freq data = a1_sort; 
by CRIT1 AVISITN; 
where ITTFL='Y';
tables trtpn * crit1fl / chisq outpct out=out_a1; 
run;


%let data=work.adeff_sort;
%let class=TRTPN;
%let list=crit1fl;
%Macro freq;
data base;
length variable $50 AVISITN 8 class $20 class_type $50 number $20 pct $20 pvalue $20;
if 0; 
run;

%let count_list = %sysfunc(countw(&list.));

%do i=1 %to &count_list.;
	%let x=%scan(&list., &i.);

	proc freq data=&data noprint;
	by CRIT1 AVISITN; 
	where ITTFL="Y";
	tables &x /  out=a0_&x;
	run;

	proc freq data=&data noprint;
	by CRIT1 AVISITN; 
	tables &x*&class / chisq outpct out=a1_&x;
	run;

	data a0;
	length variable $50;
	set a0_&x;
	variable="&x";
	class="All";
	class_type=cats(&x);
	number=put(count, 8.0);
	pct=put(percent, 8.2);
	drop &x count percent CRIT1;
	run;

	data a1;
	length variable $50;
	set a1_&x;
	variable = "&x";
	if &class=. then delete;
	class=cats(&class);
	class_type=cats(&x);
	number=put(count, 8.0);
	pct=put(PCT_COL, 8.2);
	drop &x count PCT_COL PERCENT PCT_ROW &class CRIT1;
	run;

	data a0_1;
	length variable $50;
	set a0 a1;
	run;

	proc freq data=&data noprint;
	by CRIT1 AVISITN; 
	tables &x*&class / chisq outpct;
	output out = a2_&x._pvalue chisq;
	run;

	data a2_pvalue;
	length variable $50;
	set a2_&x._pvalue(keep= n P_PCHI AVISITN);
	variable="&x";
	class="All";
	class_type="All";
	number=put(n, 8.0);
	drop &x n;
	run;

	data a3;
	retain variable AVISITN class class_type number pct P_PCHI;
	set a0_1 a2_pvalue;
	run;

	proc sort data=a3;
	by class class_type;
	run;

	data table1_&x;
	length pvalue $20;
	set a3;
	if class="All" and class_type="All" then pct_std="100";
	if missing(P_PCHI) then pvalue="";
	else if P_PCHI<0.0001 then pvalue="<.0001";
	else do;
		pvalue = strip(put(P_PCHI, 6.4));
		if substr(pvalue, 1, 1) = "." then pvalue = cats("0", pvalue);
	end;
	drop P_PCHI;
	run;

	proc append base=base data=table1_&x force;
	run;

%end;

data table1_freq;
set base;
run;

proc sort data=table1_freq;
by AVISITN class class_type;
run;

%mend;
%freq;

/*排版*/
proc sql;
create table table1_1 as 
select a.*, coalesce(b.sum, c.sum) as sum
from table1_freq as a left join 
(select AVISITN, class, put(sum(input(strip(number), 2.)), best.) as sum from table1_freq where class_type is not null group by AVISITN, class having class^="All") as b
on a.AVISITN=b.AVISITN and a.class=b.class left join 
(select AVISITN, class, class_type, number as sum from table1_freq where class="All" and class_type="All") as c
on a.AVISITN=c.AVISITN and a.class="All";
quit;

data table1_formatted;
set table1_1;
length label $50 val $40;
if  AVISITN = 0  then do; ord = 1; label = "Baseline"; val = cat("0 / ", strip(number)); output; end;
else if AVISITN = 3 and class_type="Y"  then do; ord = 2; label = "Month 3"; val =  cat(strip(number), " / ", strip(sum), " (", strip(pct), ")"); output; end;
else if AVISITN = 6 and class_type="Y"  then do; ord = 3; label = "Month 6"; val =  cat(strip(number), " / ", strip(sum), " (", strip(pct), ")"); output; end;
if missing(ord) then delete;
drop number pct class_type sum pvalue;
run;

proc sort data=table1_formatted out=table1_formatted_1;
by ord label class;run;

proc transpose data=table1_formatted_1 out=table1_transposed (drop=_NAME_) prefix=trt_;
    by ord label;
    id class;
    var val;
run;

proc sql;
create table table1_p as 
select a.*, b.pvalue
from table1_transposed as a left join (select AVISITN, pvalue, case when AVISITN=3 then 2 when AVISITN=6 then 3 end as ord from table1_1 where pvalue is not null) as b
on a.ord=b.ord;
quit;

data tlf.table14_2_1;
set work.table1_p;run;

/*匯出到word*/
TITLE; 
FOOTNOTE;

options nodate nonumber missing=' ' orientation=portrait;
ods escapechar='^';
ods rtf file="C:\Users\楊淳茹\OneDrive\桌面\Resume\Linkedin 專案\CDISC\TLF\Table_14.2.1.rtf" style=Journal;

ods text='^S={font_face="Times New Roman" font_size=11pt fontweight=bold}Table 14.2.1. Responder Analysis by Visit.';
ods text=' ';

proc report data=tlf.table14_2_1 headskip split='|'
style(report)={width=100% cellpadding=2pt cellspacing=0pt rules=groups frame=hsides}
style(header)={font_face="Times New Roman" font_size=9pt fontweight=bold}
style(column)={font_face="Times New Roman" font_size=8.5pt};
column ord label trt_all trt_0 trt_1 pvalue;
define ord  / order noprint;
define label / "Visit" style(column)={just=left   cellwidth=2.5in};
define trt_all / "All" style(column)={just=center cellwidth=1.1in};
define trt_0 / " Placebo" style(column)={just=center cellwidth=1.1in};
define trt_1 / "Analgezia HCL 30 mg" style(column)={just=center cellwidth=1.1in};
define pvalue_all / "|P-value" style(column)={just=center cellwidth=0.9in};
run;

ods text=' ';
ods text='^S={font_face="Times New Roman" font_size=8pt}Population: Intent-to-Treat (ITT) population (ITTFL = "Y").';
ods text='^S={font_face="Times New Roman" font_size=8pt}Pearson Chi-squared test across treatment groups.';

/*關閉 ODS RTF 輸出 */
ods rtf close;

;
proc printto log=unclear;
run;
