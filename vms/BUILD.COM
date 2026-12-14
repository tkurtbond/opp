$ ! BUILD.COM - builds opp, the Oberon pretty printer, in the directory
$ ! opp's kit was unpacked in: assembles the MACRO-32 in [.KIT], opp's
$ ! and poc's runtime's, links [.BIN]OPP.EXE, and makes the help library
$ ! OPP.HLB from OPP.HLP. It needs MACRO, LINK and LIBRARY alone, not poc.
$ ! Then @SETUP defines the command OPP (README.TXT). Written for opp's kit
$ ! (tools/make-vax-kit, VAX-VMS-PORT.md step 7).
$ !
$ !   @BUILD
$ !
$ ! To build again, delete [.BIN]OPP.EXE first; BUILD.COM builds only what
$ ! is not there. Each step's start, end and CPU time are shown, and last
$ ! the CPU and elapsed time in all.
$ PROC = F$ENVIRONMENT("PROCEDURE")
$ TOP = F$PARSE(PROC, , , "DEVICE") + F$PARSE(PROC, , , "DIRECTORY")
$ TOP_OPEN = F$EXTRACT(0, F$LENGTH(TOP) - 1, TOP)
$ CLOSE_BRACKET = F$EXTRACT(F$LENGTH(TOP) - 1, 1, TOP)
$ KIT_DIR = TOP_OPEN + ".KIT" + CLOSE_BRACKET
$ BIN_DIR = TOP_OPEN + ".BIN" + CLOSE_BRACKET
$ SAVED_DEFAULT = F$ENVIRONMENT("DEFAULT")
$ ! OPP.COM links poc's runtime from POC$RTL: when that is defined, so it
$ ! names [.KIT] while it runs, and any definition of the process's own is
$ ! put back after
$ SAVED_RTL = F$TRNLNM("POC$RTL", "LNM$PROCESS")
$ TOTAL_CPU_START = F$GETJPI("", "CPUTIM")
$ GOSUB CLOCK_NOW
$ TOTAL_START = CLOCK_SECONDS
$ IF F$SEARCH(BIN_DIR + "OPP.EXE") .NES. "" THEN GOTO HELP_LIBRARY
$ IF F$SEARCH(KIT_DIR + "OPP.COM") .NES. "" THEN GOTO KIT_THERE
$ WRITE SYS$ERROR "BUILD: there is no ", KIT_DIR, "OPP.COM; unpack the kit here first"
$ EXIT %X10000014
$KIT_THERE:
$ ON WARNING THEN GOTO FAILED
$ ON CONTROL_Y THEN GOTO FAILED
$ SET DEFAULT 'KIT_DIR'
$ DEFINE/NOLOG POC$RTL 'KIT_DIR'
$ STEP = "assembling and linking OPP.EXE"
$ GOSUB START_STEP
$ MACRO/OBJECT POCRTL.MAR
$ @OPP
$ RENAME OPP.EXE 'BIN_DIR'OPP.EXE
$ DELETE/NOLOG *.OBJ;*
$ DELETE/NOLOG OPP.OPT;*
$ SET DEFAULT 'SAVED_DEFAULT'
$ DEASSIGN POC$RTL
$ IF SAVED_RTL .NES. "" THEN DEFINE/NOLOG POC$RTL 'SAVED_RTL'
$ GOSUB END_STEP
$HELP_LIBRARY:
$ ON WARNING THEN GOTO FAILED
$ IF F$SEARCH(TOP + "OPP.HLB") .NES. "" THEN GOTO DONE
$ STEP = "making the help library OPP.HLB"
$ GOSUB START_STEP
$ LIBRARY/CREATE/HELP 'TOP'OPP.HLB 'TOP'OPP.HLP
$ GOSUB END_STEP
$DONE:
$ WRITE SYS$OUTPUT F$TIME(), " BUILD: opp is built; now @", TOP, "SETUP"
$ GOSUB TOTAL
$ EXIT 1
$FAILED:
$ STATUS = $STATUS
$ SET NOON
$ SET DEFAULT 'SAVED_DEFAULT'
$ IF F$TRNLNM("POC$RTL", "LNM$PROCESS") .NES. "" THEN DEASSIGN POC$RTL
$ IF SAVED_RTL .NES. "" THEN DEFINE/NOLOG POC$RTL 'SAVED_RTL'
$ WRITE SYS$ERROR F$TIME(), " BUILD: building opp failed"
$ GOSUB TOTAL
$ EXIT STATUS .OR. %X10000000
$ !
$START_STEP:
$ WRITE SYS$OUTPUT F$TIME(), " BUILD: ", STEP, ": started"
$ CPU_START = F$GETJPI("", "CPUTIM")
$ RETURN
$END_STEP:
$ CPU = (F$GETJPI("", "CPUTIM") - CPU_START) / 100
$ WRITE SYS$OUTPUT F$TIME(), " BUILD: ", STEP, ": done, ", F$STRING(CPU), " s of CPU"
$ RETURN
$ !
$ ! LINE, the CPU time and the elapsed time since the start, in all
$TOTAL:
$ TOTAL_CPU = (F$GETJPI("", "CPUTIM") - TOTAL_CPU_START) / 100
$ GOSUB CLOCK_NOW
$ TOTAL_S = CLOCK_SECONDS - TOTAL_START
$ LINE = F$TIME() + " BUILD: total: " + F$STRING(TOTAL_CPU) + " s of CPU, " + -
    F$STRING(TOTAL_S / 3600) + ":" + -
    F$FAO("!2ZL", TOTAL_S / 60 - TOTAL_S / 3600 * 60) + ":" + -
    F$FAO("!2ZL", TOTAL_S - TOTAL_S / 60 * 60) + " elapsed"
$ WRITE SYS$OUTPUT LINE
$ RETURN
$ !
$ ! CLOCK_SECONDS, the time now in seconds since 1970, for the elapsed
$ ! time: the days since 1970-01-01 by the Gregorian calendar's eras of
$ ! 400 years, each year counted from March (as poc's kit's BUILD.COM)
$CLOCK_NOW:
$ CLOCK_T = F$TIME()
$ CLOCK_Y = F$INTEGER(F$CVTIME(CLOCK_T, , "YEAR"))
$ CLOCK_M = F$INTEGER(F$CVTIME(CLOCK_T, , "MONTH"))
$ CLOCK_D = F$INTEGER(F$CVTIME(CLOCK_T, , "DAY"))
$ IF CLOCK_M .LE. 2 THEN CLOCK_Y = CLOCK_Y - 1
$ CLOCK_ERA = CLOCK_Y / 400
$ CLOCK_YEAR = CLOCK_Y - CLOCK_ERA * 400
$ CLOCK_MP = CLOCK_M - 3
$ IF CLOCK_M .LE. 2 THEN CLOCK_MP = CLOCK_M + 9
$ CLOCK_DAY = CLOCK_YEAR * 365 + CLOCK_YEAR / 4 - CLOCK_YEAR / 100 + -
    (153 * CLOCK_MP + 2) / 5 + CLOCK_D - 1
$ CLOCK_SECONDS = (CLOCK_ERA * 146097 + CLOCK_DAY - 719468) * 86400 + -
    F$INTEGER(F$CVTIME(CLOCK_T, , "HOUR")) * 3600 + -
    F$INTEGER(F$CVTIME(CLOCK_T, , "MINUTE")) * 60 + -
    F$INTEGER(F$CVTIME(CLOCK_T, , "SECOND"))
$ RETURN
