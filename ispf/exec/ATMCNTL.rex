/* REXX - ATM SIMULATOR ISPF DIALOG CONTROLLER                     */
/* DRIVES ISPF PANEL FLOW FOR THE MATH-POWERED ATM SIMULATOR       */
/* PANELS: ATML000 (LOGIN) -> ATML010 (PIN) -> ATMM000 (MENU)     */
/*         -> ATMW000/ATMW010 (WITHDRAW) / ATMD000 (DEPOSIT)      */
/*         -> ATMB000 (BENFORD ANALYSIS)                            */
/*                                                                  */
/* TO INSTALL:                                                      */
/*   LIBDEF ISPPLIB DATASET ID('HLQ.ATM.PANELS')                   */
/*   LIBDEF ISPMLIB DATASET ID('HLQ.ATM.MSGS')                    */
/*   LIBDEF ISPSLIB DATASET ID('HLQ.ATM.SKELS')                   */

/* ACCOUNT DATABASE (IN-MEMORY) */
acct.0 = 3
acct.1.card = '4532015112830366'
acct.1.name = 'ALICE NAKAMOTO'
acct.1.bal  = 15000.00
acct.1.type = 'CHECKING'
acct.1.hash = 77498498    /* H(1234) */

acct.2.card = '5425233430109903'
acct.2.name = 'BOB MERKLE'
acct.2.bal  = 4250.75
acct.2.type = 'SAVINGS'
acct.2.hash = 77498498

acct.3.card = '4916338506082832'
acct.3.name = 'CAROL DIFFIE'
acct.3.bal  = 89432.10
acct.3.type = 'CHECKING'
acct.3.hash = 77498498

/* DENOMINATION TABLE */
denom.0 = 6
denom.1 = 1; denom.2 = 5; denom.3 = 10
denom.4 = 20; denom.5 = 50; denom.6 = 100

/* BENFORD EXPECTED PERCENTAGES */
benford.1 = 0.3010; benford.2 = 0.1761; benford.3 = 0.1249
benford.4 = 0.0969; benford.5 = 0.0792; benford.6 = 0.0669
benford.7 = 0.0580; benford.8 = 0.0512; benford.9 = 0.0458

/* TRANSACTION LOG */
txn.0 = 0

/* ============================================================= */
/* MAIN LOOP                                                      */
/* ============================================================= */
DO FOREVER
  /* LOGIN SCREEN */
  CARDNUM = ''
  ERRMSG = ''
  ADDRESS ISPEXEC "VPUT (CARDNUM ERRMSG) SHARED"
  ADDRESS ISPEXEC "DISPLAY PANEL(ATML000)"
  IF RC > 0 THEN LEAVE

  ADDRESS ISPEXEC "VGET (CARDNUM) SHARED"

  /* LUHN VALIDATION */
  IF \luhn_check(CARDNUM) THEN DO
    ERRMSG = 'LUHN MOD-10 CHECK FAILED - INVALID CARD'
    ADDRESS ISPEXEC "VPUT (ERRMSG) SHARED"
    ADDRESS ISPEXEC "SETMSG MSG(ATMM005)"
    ITERATE
  END

  /* FIND ACCOUNT */
  acct_idx = 0
  DO i = 1 TO acct.0
    IF acct.i.card = CARDNUM THEN DO
      acct_idx = i
      LEAVE
    END
  END
  IF acct_idx = 0 THEN DO
    ERRMSG = 'CARD NOT FOUND IN ACCOUNT DATABASE'
    ADDRESS ISPEXEC "VPUT (ERRMSG) SHARED"
    ADDRESS ISPEXEC "SETMSG MSG(ATMM006)"
    ITERATE
  END

  /* PIN SCREEN */
  PIN = ''
  ERRMSG = ''
  ADDRESS ISPEXEC "VPUT (CARDNUM PIN ERRMSG) SHARED"
  ADDRESS ISPEXEC "DISPLAY PANEL(ATML010)"
  IF RC > 0 THEN ITERATE

  ADDRESS ISPEXEC "VGET (PIN) SHARED"

  /* HASH AND VERIFY PIN */
  pin_hash = hash_pin(PIN)
  IF pin_hash \= acct.acct_idx.hash THEN DO
    ADDRESS ISPEXEC "SETMSG MSG(ATMM007)"
    ITERATE
  END

  /* AUTHENTICATED - MAIN MENU LOOP */
  ACCTNAME = acct.acct_idx.name
  ACCTTYPE = acct.acct_idx.type

  DO FOREVER
    BALANCE = FORMAT(acct.acct_idx.bal, 10, 2)
    ERRMSG = ''
    ZCMD = ''
    ADDRESS ISPEXEC "VPUT (ACCTNAME ACCTTYPE BALANCE ERRMSG ZCMD) SHARED"
    ADDRESS ISPEXEC "DISPLAY PANEL(ATMM000)"
    IF RC > 0 THEN LEAVE

    ADDRESS ISPEXEC "VGET (ZCMD) SHARED"

    SELECT
      WHEN ZCMD = '1' THEN NOP  /* BALANCE SHOWN ON MENU */

      WHEN ZCMD = '2' THEN CALL do_withdraw

      WHEN ZCMD = '3' THEN CALL do_deposit

      WHEN ZCMD = '4' THEN CALL do_benford

      WHEN ZCMD = '5' THEN LEAVE  /* LOGOUT */

      OTHERWISE NOP
    END
  END
END

SAY 'ATM SESSION ENDED. THANK YOU.'
EXIT 0

/* ============================================================= */
/* LUHN ALGORITHM (MOD-10)                                        */
/* ============================================================= */
luhn_check: PROCEDURE
  ARG card
  card = STRIP(card)
  total = 0
  is_double = 0
  DO i = LENGTH(card) TO 1 BY -1
    d = SUBSTR(card, i, 1)
    IF \DATATYPE(d, 'N') THEN RETURN 0
    IF is_double THEN DO
      d = d * 2
      IF d > 9 THEN d = d - 9
    END
    total = total + d
    is_double = \is_double
  END
  RETURN (total // 10 = 0)

/* ============================================================= */
/* PIN HASH: H(p) = (p * 7919 + 104729) MOD 99999989             */
/* ============================================================= */
hash_pin: PROCEDURE
  ARG pin
  RETURN (pin * 7919 + 104729) // 99999989

/* ============================================================= */
/* WITHDRAWAL WITH DP-OPTIMAL DISPENSING                          */
/* ============================================================= */
do_withdraw:
  WDAMT = ''
  ERRMSG = ''
  BALANCE = FORMAT(acct.acct_idx.bal, 10, 2)
  ADDRESS ISPEXEC "VPUT (WDAMT ERRMSG BALANCE) SHARED"
  ADDRESS ISPEXEC "DISPLAY PANEL(ATMW000)"
  IF RC > 0 THEN RETURN

  ADDRESS ISPEXEC "VGET (WDAMT) SHARED"
  amt = WDAMT + 0

  IF amt > acct.acct_idx.bal THEN DO
    ADDRESS ISPEXEC "SETMSG MSG(ATMM010)"
    RETURN
  END
  IF amt > 5000 THEN DO
    ADDRESS ISPEXEC "SETMSG MSG(ATMM011)"
    RETURN
  END

  /* DP SOLVE */
  dp.0 = 0
  DO i = 1 TO amt
    dp.i = 9999
    dp_denom.i = 0
  END
  DO i = 1 TO amt
    DO j = 1 TO denom.0
      IF denom.j <= i THEN DO
        remain = i - denom.j
        IF remain = 0 THEN cand = 1
        ELSE IF dp.remain < 9999 THEN cand = dp.remain + 1
        ELSE cand = 9999
        IF cand < dp.i THEN DO
          dp.i = cand
          dp_denom.i = j
        END
      END
    END
  END

  /* BACKTRACK */
  bills. = 0
  trace = amt
  DO WHILE trace > 0
    j = dp_denom.trace
    bills.j = bills.j + 1
    trace = trace - denom.j
  END

  /* DISPLAY RESULT */
  DISPAMT  = FORMAT(amt, 7, 2)
  TOTBILLS = dp.amt
  acct.acct_idx.bal = acct.acct_idx.bal - amt
  NEWBAL   = FORMAT(acct.acct_idx.bal, 10, 2)
  BILLS100 = bills.6; BILLS050 = bills.5; BILLS020 = bills.4
  BILLS010 = bills.3; BILLS005 = bills.2; BILLS001 = bills.1

  ADDRESS ISPEXEC "VPUT (DISPAMT TOTBILLS NEWBAL) SHARED"
  ADDRESS ISPEXEC "VPUT (BILLS100 BILLS050 BILLS020) SHARED"
  ADDRESS ISPEXEC "VPUT (BILLS010 BILLS005 BILLS001) SHARED"
  ADDRESS ISPEXEC "DISPLAY PANEL(ATMW010)"

  /* LOG FOR BENFORD */
  txn.0 = txn.0 + 1
  n = txn.0
  txn.n = amt

  ADDRESS ISPEXEC "SETMSG MSG(ATMM012)"
  RETURN

/* ============================================================= */
/* DEPOSIT                                                        */
/* ============================================================= */
do_deposit:
  DEPAMT = ''
  ERRMSG = ''
  BALANCE = FORMAT(acct.acct_idx.bal, 10, 2)
  ADDRESS ISPEXEC "VPUT (DEPAMT ERRMSG BALANCE) SHARED"
  ADDRESS ISPEXEC "DISPLAY PANEL(ATMD000)"
  IF RC > 0 THEN RETURN

  ADDRESS ISPEXEC "VGET (DEPAMT) SHARED"
  amt = DEPAMT + 0

  IF amt > 0 THEN DO
    acct.acct_idx.bal = acct.acct_idx.bal + amt
    txn.0 = txn.0 + 1
    n = txn.0
    txn.n = amt
    ADDRESS ISPEXEC "SETMSG MSG(ATMM013)"
  END
  RETURN

/* ============================================================= */
/* BENFORD'S LAW ANALYSIS                                         */
/* CHI-SQUARED GOODNESS-OF-FIT TEST                               */
/* ============================================================= */
do_benford:
  TXNCOUNT = txn.0

  IF txn.0 < 10 THEN DO
    ADDRESS ISPEXEC "SETMSG MSG(ATMM020)"
    RETURN
  END

  /* COUNT LEADING DIGITS */
  dig. = 0
  DO i = 1 TO txn.0
    amt_str = txn.i
    DO c = 1 TO LENGTH(amt_str)
      ch = SUBSTR(amt_str, c, 1)
      IF DATATYPE(ch, 'N') & ch > 0 THEN DO
        dig.ch = dig.ch + 1
        LEAVE
      END
    END
  END

  /* CHI-SQUARED */
  chisq = 0
  DO d = 1 TO 9
    obs = dig.d / txn.0
    exp = benford.d
    diff = obs - exp
    IF exp > 0 THEN
      chisq = chisq + (diff * diff / exp) * txn.0
    /* FORMAT FOR DISPLAY */
    INTERPRET "OBS" || d "= FORMAT(obs, 2, 4)"
  END

  CHISQ = FORMAT(chisq, 5, 4)
  IF chisq > 16.919 THEN FRAUDSTS = '*** FRAUD ALERT ***'
  ELSE FRAUDSTS = 'NORMAL'

  ADDRESS ISPEXEC "VPUT (TXNCOUNT CHISQ FRAUDSTS) SHARED"
  ADDRESS ISPEXEC "VPUT (OBS1 OBS2 OBS3 OBS4 OBS5) SHARED"
  ADDRESS ISPEXEC "VPUT (OBS6 OBS7 OBS8 OBS9) SHARED"
  ADDRESS ISPEXEC "DISPLAY PANEL(ATMB000)"
  RETURN
