
/*------------------------------
/* SOURCE FILE NAME: rtfile1.c
/*------------------------------
/*  0 */

#include "rt.h"
#include "rt1.h"
#include "rt2.h"
#include "restpars.h"                                                 /*;AN000;4*/
#include "direct.h"
#include "string.h"
#include <stdio.h>
#include "dos.h"                                                      /*;AN000;2*/
#include "comsub.h"             /* common subroutine def'n */
#include "doscalls.h"
#include "error.h"

char ext_attrib_buff[4086];					      /*;AN000;3*/

extern BYTE rtswitch;
extern BYTE control_flag;
extern BYTE control_flag2;
extern unsigned dest_file_handle;
extern unsigned src_file_handle;
extern BYTE dest_file_spec[MAXFSPEC+3];
extern struct FileFindBuf filefindbuf;

extern struct file_header_new far *fheadnew;   /*;AN000;3 */

/* Keep partial data in a new file in the selected destination directory. */
static char pending[MAXFSPEC+3];
static char saved[MAXFSPEC+3];
static unsigned temp_number;
static int saved_original;
static BYTE original_dir[MAXPATH+1];

static void temp_name(char *name, BYTE drive)
{
    sprintf(name, "%c:RT%04X.$$$", drive, temp_number++);
}

static WORD enter_directory(BYTE *path, BYTE drive)
{
    char full[MAXPATH+3], *separator;
    if (strlen(path) >= MAXPATH || *path != '\\')
        return FALSE;
    full[0] = drive;
    full[1] = ':';
    strcpy(full+2, path);
    if (!chdir(full)) return TRUE;
    separator = full+3;
    while ((separator = com_strchr(separator, '\\')) != NULL) {
        *separator = 0;
        if (chdir(full) && mkdir(full)) return FALSE;
        *separator++ = '\\';
    }
    mkdir(full);
    return chdir(full) ? FALSE : TRUE;
}

WORD open_dest_file(finfo,destd)
struct file_info *finfo;
BYTE destd;
{
    WORD rc;
    unsigned first = temp_number;
    if (enter_directory(finfo->path, destd) != TRUE)
        return FALSE;
    if (finfo->fflag & EXT_ATTR_FLAG)
        read_the_extended_attributes(finfo->ea_offset);
    do {
        temp_name(pending, destd);
        if (!strcmp(pending,dest_file_spec)) continue;
        rc = create_the_file(finfo->fflag);
        if (!rc) return TRUE;
        if (rc != ERROR_FILE_EXISTS && rc != ERROR_ALREADY_EXISTS) break;
    } while (temp_number != first);
    pending[0] = 0;
    return FALSE;
}

void discard_partial(void)
{
    if (dest_file_handle != 0xffff) {
        DOSCLOSE(dest_file_handle);
        dest_file_handle = 0xffff;
    }
    if (pending[0]) {
        DOSSETFILEMODE((char far *)pending,0,0L);
        DOSDELETE((char far *)pending,0L);
        pending[0] = 0;
    }
    if (saved_original) {
        if (rename(saved,dest_file_spec))
            fprintf(stderr,"RESTORE: Original file saved as %c:%s%s%s\n",
                    saved[0],original_dir,original_dir[1] ? "\\" : "",saved+2);
        saved_original = 0;
    }
}

/* DOS rename cannot replace a name. Keep the original until the new name exists. */
static void install_file(BYTE drive, BYTE *directory)
{
    WORD mode, rc;
    unsigned first = temp_number;
    if (rtswitch & NOTEXIST) {
        /* DOS rename refuses to replace a name created during the transfer. */
        if (rename(pending,dest_file_spec)) {
            display_it(FILE_CREATION_ERROR,STND_ERR_DEV,0,NO_RESPTYPE,(BYTE)UTIL_MSG);
            usererror(CREATIONERROR);
        }
        pending[0] = 0;
        return;
    }
    rc = DOSQFILEMODE((char far *)dest_file_spec,(unsigned far *)&mode,0L);
    if (!rc) {
        WORD unused;
        if (mode & SUBDIR) usererror(CREATIONERROR);
        do {
            temp_name(saved,drive);
            rc = DOSQFILEMODE((char far *)saved,(unsigned far *)&unused,0L);
            if (rc == ERROR_FILE_NOT_FOUND) break;
            if (rc || first == temp_number) usererror(CREATIONERROR);
        } while (1);
        if (rename(dest_file_spec,saved)) usererror(CREATIONERROR);
        strcpy(original_dir,directory);
        saved_original = 1;
    } else if (rc != ERROR_FILE_NOT_FOUND) {
        usererror(CREATIONERROR);
    }
    if (rename(pending,dest_file_spec)) usererror(CREATIONERROR);
    pending[0] = 0;
    if (saved_original) {
        saved_original = 0;
        if (mode & 1) DOSSETFILEMODE((char far *)saved,mode & ~1,0L);
        if (DOSDELETE((char far *)saved,0L)) usererror(CREATIONERROR);
    }
}

/********************************************************/
/*
/*  SUBROUTINE NAME: create_the_file
/*
/*  DESCRIPTIVE NAME :	Create the target file.
/*			Use DOS 4.00 Extended Create Function 6C00h
/*			Remember to handle Extended Attributes!
/*
/********************************************************/
#define EXTENDEDOPEN 0x6c00					      /*;AN000;3*/
WORD create_the_file(fflag)
BYTE fflag;
{								      /*;AN000;3*/
	WORD	action; 					      /*;AN000;3*/
	WORD	retcode;					      /*;AN000;3*/
	union REGS reg; 					      /*;AN000;3*/
	struct parm_list ea_parmlist;				      /*;AN000;3 Parameter list for extended open*/

	ea_parmlist.ext_attr_addr = (DWORD)(char far *)&ext_attrib_buff[0];/*;AN000;3*/
	ea_parmlist.num_additional = 0; 			      /*;AN000;3*/

	retcode = NOERROR;					      /*;AN000;3*/
	reg.x.ax = EXTENDEDOPEN;	      /* Function */	      /*;AN000;3*/
	reg.x.bx = 0x0081;		      /* Mode */	      /*;AN000;3*/
	reg.x.cx = 0;			      /* Attribute */	      /*;AN000;3*/
        reg.x.dx = 0x110;  /* Create new. Never replace a colliding name. */

        reg.x.si = (WORD)pending;

	if ((fflag & EXT_ATTR_FLAG) == EXT_ATTR_FLAG)		      /*;AN000;3*/
	  reg.x.di = (WORD)&ea_parmlist;	/* Parmlist */	      /*;AN000;3*/
	 else
	  reg.x.di = 0xffff;			/* No parmlist */     /*;AN000;3*/

	intdos(&reg,&reg);					      /*;AN000;3*/
	if (reg.x.cflag & CARRY)     /* If there was an error	      /*;AN000;3*/
	 retcode = reg.x.ax;		  /*  then set return code    /*;AN000;3*/

        else dest_file_handle = reg.x.ax;

	return(retcode);					      /*;AN000;3*/
}								      /*;AN000;3*/
/********************************************************/
/*
/*  SUBROUTINE NAME: read_the_extended_attributes
/*
/*  DESCRIPTIVE NAME :	reads in the extended attributes
/*
/********************************************************/
void read_the_extended_attributes(ea_offset)			      /*;AN000;3*/
DWORD	ea_offset;						      /*;AN000;3*/
{								      /*;AN000;3*/
	WORD	ea_len; 					      /*;AN000;3*/
	DWORD	file_position;					      /*;AN000;3*/
	WORD	read_count;					      /*;AN000;3*/
	WORD	retcode;					      /*;AN000;3*/
        if (DOSCHGFILEPTR(src_file_handle,ea_offset,0,(DWORD far *)&file_position) ||
            DOSREAD(src_file_handle,(char far *)&ea_len,sizeof(ea_len),(unsigned far *)&read_count) ||
            read_count != sizeof(ea_len) || ea_len > sizeof(ext_attrib_buff) ||
            DOSREAD(src_file_handle,(char far *)ext_attrib_buff,ea_len,(unsigned far *)&read_count) ||
            read_count != ea_len)
            unexperror(NOBACKUPFILE);
}								      /*;AN000;3*/

/****************  START OF SPECIFICATION  ********************************
/*
/*  SUBROUTINE NAME :  set_attributes_and_close
/*
/*  DESCRIPTIVE NAME :	Set the file attributes and close the file
/*
/*  FUNCTION: Set the attributes and last write date/time of the file just
/*	      restored to be like those of the backup file.
/*
/********************* END OF SPECIFICATIONS ********************************/
int set_attributes_and_close(finfo,destd)
struct file_info *finfo;
BYTE destd;
{
   struct FileStatus fileinfo_buf;
   WORD destdnum;
   WORD buflen = sizeof(struct FileStatus);

   WORD retcode;

   destdnum = destd - 'A' + 1;

   /************************************************************************/
   /* call DosQFileInfo: Request date and time of the dest file 	   */
   /************************************************************************/
   retcode = DOSQFILEINFO (
       (unsigned)dest_file_handle,	/* File handle */
       (unsigned)1,			/* File info data required */
       (char far *)&fileinfo_buf,	/* File info buffer */
       (unsigned)buflen);		/* File info buffer size */

   /*if fail, unexperror "file creation error"*/
   if (retcode != NOERROR)
    { display_it(FILE_CREATION_ERROR,STND_ERR_DEV,0,NO_RESPTYPE,(BYTE)UTIL_MSG);     /*;AN000;6*/
      usererror(retcode);
    }
   /************************************************************************/
   /* call DosSetFileInfo: Set date and time in dest file as the same date */
   /* and time in finfo 						   */
   /************************************************************************/
   fileinfo_buf.write_date = finfo->fdate;
   fileinfo_buf.write_time = finfo->ftime;
   retcode = DOSSETFILEINFO (
       (unsigned)dest_file_handle,	/* File handle */
       (unsigned)1,			/* File info data required */
       (char far *)&fileinfo_buf,	/* File info buffer */
       (unsigned)buflen);		/* File info buffer size */

   /*if fail, unexperror "file creation error"*/
   if (retcode != NOERROR)
    { display_it(FILE_CREATION_ERROR,STND_ERR_DEV,0,NO_RESPTYPE,(BYTE)UTIL_MSG);     /*;AN000;6*/
      usererror(retcode);
    }

   /******************************************************************/
   /*close dest file						     */
   /******************************************************************/
   retcode = DOSCLOSE(dest_file_handle);
   dest_file_handle = 0xffff;
   if (retcode) usererror(retcode);

   /******************************************************************/
   /*DosSetFileMode to set file attrib of d:infspec(from input line) */
   /*to be the attrib in finfo structure			     */
   /******************************************************************/
   finfo->attrib = finfo->attrib & 0xffdf;
   retcode = DOSSETFILEMODE((char far *)pending,finfo->attrib,0L);
   if (retcode) usererror(retcode);
   install_file(destd,finfo->path);


   /******************************************************************/
   /*reset flag PARTIAL 					     */
   /******************************************************************/
   set_reset_test_flag(&control_flag,PARTIAL,RESET);

return(0);	/* wrw! */

} /*end of subroutine*/

/****************  START OF SPECIFICATION  ********************************
/*
/*  SUBROUTINE NAME :  dos_write_error
/*
/*  DESCRIPTIVE NAME : Determine the cause of the error during
/*		       DOS write, and output message according to it.
/*
/*  FUNCTION:  If error returned from get free space of the disk
/*	       is caused by disk full, a message "target disk is
/*	       full" is output to the user.
/*	       Otherwise, the error is caused by other reason, and
/*	       a message "file creation error" is output to the user.
/*
/*
/********************** END OF SPECIFICATIONS *******************************/
int dos_write_error(buf_size,destd)
DWORD buf_size;
BYTE destd;
{
   DWORD free_space;
   WORD drive_num;
   struct fsinfo fsinfo_buf;

   WORD retcode;

   /******************************************************************/
   /*DosQFsinfo: get free space in the hard disk		     */
   /******************************************************************/
   drive_num = destd - 'A' + 1;
   retcode = DOSQFSINFO
      ((unsigned)drive_num,	      /* Drive number - 0=default, 1=A, etc */
       (unsigned)1,		      /* File system info required */
       (char far *)&fsinfo_buf,
       (unsigned)FSINFO_BYTES	      /* File system info buffer size */
      );

   if (retcode) { com_msg(retcode); usererror(CREATIONERROR); }
   free_space = fsinfo_buf.sectors_per_alloc_unit *
		fsinfo_buf.available_alloc_unit *
		fsinfo_buf.bytes_per_sector;


   /******************************************************************/
   /*if the free space left is less than buffer size for file read   */
   /* and write, output msg "target is full", and "file creation     */
   /* error", otherwise, output "file creation error".               */
   /******************************************************************/
   if ( free_space < buf_size)
    { display_it(TARGET_IS_FULL,STND_ERR_DEV,0,NO_RESPTYPE,(BYTE)UTIL_MSG);	     /*;AN000;6*/

      display_it(LAST_FILE_NOT_RESTORED,STND_ERR_DEV,0,NO_RESPTYPE,(BYTE)UTIL_MSG);  /*;AN000;6*/
      usererror(TARGETFULL);
   }
   else
    { display_it(FILE_CREATION_ERROR,STND_ERR_DEV,0,NO_RESPTYPE,(BYTE)UTIL_MSG);     /*;AN000;6*/
      usererror(CREATIONERROR);
    }
   /*endif*/

	return(0);	/* wrw! */

}/*end of subroutine*/
