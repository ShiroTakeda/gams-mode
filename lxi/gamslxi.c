/*
  gamslxi.c	C program for making the LXI file from the LST file.

  Copyright (C) 2009-2018 Shiro Takeda <shiro.takeda@gmail.com>

  Version: 2.0
  $Id: gamslxi.c,v 1.1 2009/06/15 17:13:18 st Exp $
  Time-stamp: <2025-10-21 16:26:54 st>

  Author: Shiro Takeda
  Maintainer: Shiro Takeda
  First Created: Wed Dec 10 2008
  Copyright (C) 2008-2018 Shiro Takeda

  This program is free software; you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation; either version 2, or (at your option)
  any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  A copy of the GNU General Public License can be obtained from this
  program's author (send electronic mail to
  shiro.takeda@gmail.com) or from the Free Software Foundation,
  Inc., 675 Mass Ave, Cambridge, MA 02139, USA.


  Description:

  This program is used for making LXI file from LST file.
  This is called through `gams-lxi'.

  Compilation etc.:

  This program uses only the standard C library, so any C compiler can be
  used.  Link the library statically, so that gamslxi.exe does not need
  other DLL files.

  Visual Studio (in "x64 Native Tools Command Prompt"):

  % cl /O2 /MT /Fe:gamslxi.exe gamslxi.c

  MinGW-w64:

  % gcc -O2 -static -o gamslxi.exe gamslxi.c

  Embarcadero C++Builder command line tool:

  % bcc32 -w -O2 gamslxi.c

  Do not use gcc of Cygwin, because the binary needs cygwin1.dll.

  Usage:
  gamslxi.exe [lst file] [output file]

  If the output file is omitted, the result is written to the standard
  output.

*/

#include <stdio.h>
#include <stdlib.h>		/* for exit */
#include <string.h>		/* for strncmp */


#define PAGEW 256

char gamsver[]="1.0";	/* Version number */

/* The output file */
static FILE *fout;

/* Line number of the line read last. */
static int linum = 0;

/* The item found last.  It is written when the next item is found. */
static char type_l[6] = "Z";
static int linum_l = 0;
static char ma_l[PAGEW] = "";

/* Type of the item before the item found last. */
static char type_ll[6] = "Z";

/* Prototype */
void usage (void);

/* Read a line into LINE, whose size is PAGEW.  Return 0 at the end of the
   file.  The rest of a line longer than PAGEW is skipped, so that LINUM is
   always the line number in the file. */
static int read_line(char *line, FILE *fin){
  int c;

  if (NULL == fgets(line, PAGEW, fin)) {
    return 0;
  }
  linum++;
  if (NULL == strchr(line, '\n')) {
    while ((c = getc(fin)) != EOF && c != '\n') {
      ;
    }
  }
  return 1;
}

/* Return non-zero if C ends a line. */
static int is_eol(char c){
  return (c == '\0' || c == '\n' || c == '\r' || c == '\f');
}

/* Skip one or more spaces.  Return NULL if there is no space. */
static const char *skip_spaces(const char *p){
  if (*p != ' ') {
    return NULL;
  }
  while (*p == ' ') {
    p++;
  }
  return p;
}

/* Skip one or more digits.  Return NULL if there is no digit. */
static const char *skip_digits(const char *p){
  if (*p < '0' || *p > '9') {
    return NULL;
  }
  while (*p >= '0' && *p <= '9') {
    p++;
  }
  return p;
}

/* Skip the string STR.  Return NULL if P does not start with STR. */
static const char *skip_string(const char *p, const char *str){
  size_t len = strlen(str);

  return (0 == strncmp(p, str, len)) ? p + len : NULL;
}

/* Copy the name at P to NAME.  The name ends at a space or the end of the
   line, and also at a period if PERIOD is non-zero.  Return 0 if the name is
   empty. */
static int get_name(const char *p, int period, char *name){
  int len = 0;

  while (!is_eol(p[len]) && p[len] != ' ' && !(period && p[len] == '.')) {
    len++;
  }
  memcpy(name, p, len);
  name[len] = '\0';
  return (len > 0);
}

/* Return non-zero if LINE starts with HEADING. */
static int is_heading(const char *line, const char *heading){
  return (NULL != skip_string(line, heading));
}

/* Match a heading followed by spaces and other text, such as
   "Equation Listing    SOLVE fkv Using MCP From line 260", and copy the
   whole line to NAME. */
static int match_heading_line(const char *line, const char *heading, char *name){
  const char *p = skip_string(line, heading);
  int len = 0;

  if (p == NULL || (p = skip_spaces(p)) == NULL || is_eol(*p)) {
    return 0;
  }
  while (!is_eol(line[len])) {
    len++;
  }
  memcpy(name, line, len);
  name[len] = '\0';
  return 1;
}

/* Match "---- NAME". */
static int match_bar(const char *line, char *name){
  const char *p = skip_string(line, "----");

  return (p != NULL && (p = skip_spaces(p)) != NULL && get_name(p, 0, name));
}

/* Match "---- VAR NAME" or "---- EQU NAME".  KEY is "VAR" or "EQU". */
static int match_solution(const char *line, const char *key, char *name){
  const char *p = skip_string(line, "----");

  return (p != NULL && (p = skip_spaces(p)) != NULL
	  && (p = skip_string(p, key)) != NULL
	  && (p = skip_spaces(p)) != NULL && get_name(p, 0, name));
}

/* Return the position after "---- N", where N is a number, or NULL. */
static const char *skip_bar_num(const char *line){
  const char *p = skip_string(line, "----");

  if (p == NULL || (p = skip_spaces(p)) == NULL) {
    return NULL;
  }
  return skip_digits(p);
}

/* Match "PARAMETER NAME", "SET NAME", "VARIABLE NAME", "EQUATION NAME", or
   "MODEL NAME" at P. */
static int match_display_item(const char *p, char *name){
  /* The suffix (".L" etc.) is removed from the name if PERIOD is non-zero. */
  static const struct { const char *key; int period; } keys[] = {
    { "PARAMETER", 0 }, { "SET", 0 }, { "VARIABLE", 1 }, { "EQUATION", 1 },
    { "MODEL", 1 }
  };
  const char *q;
  int i;

  for (i = 0; i < (int)(sizeof(keys) / sizeof(keys[0])); i++) {
    q = skip_string(p, keys[i].key);
    if (q != NULL && (q = skip_spaces(q)) != NULL) {
      return get_name(q, keys[i].period, name);
    }
  }
  return 0;
}

/* Return non-zero if LINE starts a new page.  Old versions of GAMS write a
   form feed.  New versions write only the header line, such as
   "GAMS 54.4.0 ... 12/16/26 20:12:06 Page 2". */
static int is_new_page(const char *line){
  const char *p, *q;

  if (line[0] == '\f') {
    return 1;
  }
  if (NULL == skip_string(line, "GAMS ")) {
    return 0;
  }
  /* The line must end with "Page N". */
  for (p = strstr(line, " Page "); p != NULL; p = strstr(p + 1, " Page ")) {
    q = skip_digits(p + 6);
    if (q != NULL) {
      while (*q == ' ') {
	q++;
      }
      if (is_eol(*q)) {
	return 1;
      }
    }
  }
  return 0;
}

/* Write the item found last. */
static void write_item(void){
  fprintf(fout,"%s %i %s\n", type_l, linum_l, ma_l);
}

/* Store the new item NAME of type TYPE on the current line. */
static void set_item(const char *type, const char *name){
  strcpy(type_ll, type_l);
  linum_l = linum;
  strcpy(type_l, type);
  strcpy(ma_l, name);
}

/* Write the item found last and store the new item.  If the item found last
   is a heading between two items of type TYPE, the heading is not written, so
   that the items that continue on the next page are in the same group. */
static void add_item(const char *type, const char *name){
  if ((strcmp(type, type_ll) != 0) || (strcmp("B", type_l) != 0)) {
    write_item();
  }
  set_item(type, name);
}

/* Write the item found last and store the new heading NAME. */
static void add_heading(const char *name){
  write_item();
  set_item("B", name);
}

/* Main function */
int main(int argc, char *argv[]){

  /* Variable declaration . */
  char line[PAGEW];
  char name[PAGEW];
  FILE *fin;
  const char *p;

  /* The heading found last.  It is empty if an item has been found after the
     heading. */
  char i_type[6] = "";

  /* Determin from where to read */
  if (argc!=3 && argc!=2){
    usage();
    exit(1);
  }
  if((fin=fopen(argv[1],"r"))==NULL){
    printf("Cannot open the input file %s.\n", argv[1]);
    exit(1);
  }
  if(argc==3 && (fout=fopen(argv[2],"w"))==NULL){
    printf("Cannot open the output file %s.\n",argv[2]);
    exit(1);
  }
  if (argc == 2) {
    fout=stdout;
  }

  while (read_line(line, fin)) {

    if ((strcmp(i_type,"b_sol") != 0)
	&& match_heading_line(line, "Solution Report", name)) {
      add_heading(name);
      strcpy(i_type, "b_sol");

    } else if ((strcmp(i_type,"b_com") != 0)
	       && is_heading(line, "C o m p i l a t i o n")) {
      if (linum_l != 0) {
	write_item();
      }
      set_item("B", "C o m p i l a t i o n");
      strcpy(i_type, "b_com");

    } else if ((strcmp(i_type,"b_exe") != 0)
	       && is_heading(line, "E x e c u t i o n")) {
      add_heading("E x e c u t i o n");
      strcpy(i_type, "b_exe");

    } else if ((strcmp(i_type,"b_inc") != 0)
	       && is_heading(line, "Include File Summary")) {
      add_heading("Include File Summary");
      strcpy(i_type, "b_inc");

    } else if ((p = skip_bar_num(line)) != NULL) {
      /* Output of a display statement.  It ends at an empty line or at the
	 end of the page. */
      if (*p == ' ' && match_display_item(p + 1, name)) {
	add_item("I", name);
	strcpy(i_type, "");
      }
      while (read_line(line, fin)) {
	if (is_eol(line[0]) || is_new_page(line)) {
	  break;
	}
	if ((p = skip_spaces(line)) != NULL && match_display_item(p, name)) {
	  add_item("I", name);
	  strcpy(i_type, "");
	}
      }

    } else if (match_solution(line, "VAR", name)) {
      add_item("G", name);
      strcpy(i_type, "");

    } else if (match_solution(line, "EQU", name)) {
      add_item("F", name);
      strcpy(i_type, "");

    } else if ((strcmp(i_type,"b_equ") != 0)
	       && match_heading_line(line, "Equation Listing", name)) {
      add_heading(name);
      strcpy(i_type, "b_equ");
      while (read_line(line, fin) && !is_new_page(line)) {
	if (match_bar(line, name)) {
	  add_item("D", name);
	  strcpy(i_type, "");
	}
      }

    } else if (((strcmp(i_type,"b_col") != 0)
		&& match_heading_line(line, "Column Listing", name))
	       || ((strcmp(i_type,"b_mod") != 0)
		   && match_heading_line(line, "Model Statistics", name))) {
      add_heading(name);
      strcpy(i_type, (line[0] == 'C') ? "b_col" : "b_mod");
      while (read_line(line, fin) && !is_new_page(line)) {
	if (match_bar(line, name)) {
	  write_item();
	  set_item("E", name);
	  strcpy(i_type, "");
	}
      }
    }
  }
  write_item();

  fclose(fin);
  fclose(fout);
  return (0);
}

void usage(void){
  fprintf(stderr,
	  "gamslxi version %s, Shiro Takeda, 2008\n"
	  "Usage: gamslxi LST-file [output-file]\n", gamsver);
  exit(0);
}
