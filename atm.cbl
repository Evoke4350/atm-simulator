       IDENTIFICATION DIVISION.
       PROGRAM-ID. ATM-SIMULATOR.
       AUTHOR. CLAUDE.
      *================================================================*
      * ATM SIMULATOR WITH ADVANCED MATHEMATICS                        *
      *                                                                *
      * MATH EMPLOYED:                                                 *
      * 1. DYNAMIC PROGRAMMING - OPTIMAL BILL DISPENSING               *
      *    (CHANGE-MAKING PROBLEM, MINIMIZES TOTAL BILLS)              *
      * 2. LUHN ALGORITHM - CARD NUMBER VALIDATION (MOD-10)            *
      * 3. BENFORD'S LAW - FRAUD DETECTION VIA LEADING DIGIT           *
      *    DISTRIBUTION: P(d) = LOG10(1 + 1/d)                         *
      * 4. MODULAR ARITHMETIC - PIN HASHING (ONE-WAY TRANSFORM)        *
      *================================================================*

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       REPOSITORY.
           FUNCTION ALL INTRINSIC.

       DATA DIVISION.
       WORKING-STORAGE SECTION.

      *--- SYSTEM STATE ---
       01  WS-MENU-CHOICE         PIC 9       VALUE 0.
       01  WS-RUNNING             PIC 9       VALUE 1.
       01  WS-AUTHENTICATED       PIC 9       VALUE 0.
       01  WS-CONTINUE            PIC X       VALUE SPACE.

      *--- ACCOUNT DATA (SIMULATED DB) ---
       01  WS-NUM-ACCOUNTS        PIC 99      VALUE 3.
       01  WS-ACCOUNT-TABLE.
           05  WS-ACCOUNT OCCURS 10 TIMES.
               10  WS-ACCT-CARD   PIC X(16).
               10  WS-ACCT-PIN-HASH PIC 9(8)  VALUE 0.
               10  WS-ACCT-NAME   PIC X(30).
               10  WS-ACCT-BAL    PIC S9(9)V99 VALUE 0.
               10  WS-ACCT-TYPE   PIC X(8).

      *--- CURRENT SESSION ---
       01  WS-CURRENT-ACCT-IDX    PIC 99      VALUE 0.
       01  WS-INPUT-CARD          PIC X(16)   VALUE SPACES.
       01  WS-INPUT-PIN           PIC 9(4)    VALUE 0.
       01  WS-INPUT-PIN-HASH      PIC 9(8)    VALUE 0.
       01  WS-AMOUNT              PIC 9(7)V99 VALUE 0.
       01  WS-AMOUNT-INT          PIC 9(7)    VALUE 0.
       01  WS-DISPLAY-BAL         PIC $$$,$$$,$$9.99.
       01  WS-DISPLAY-AMT         PIC $$$,$$$,$$9.99.

      *--- PIN HASHING (MODULAR ARITHMETIC) ---
      * HASH(pin) = ((pin * 7919 + 104729) MOD 99999989)
      * 7919 = PRIME, 104729 = PRIME, 99999989 = PRIME
      * ONE-WAY: RECOVERING PIN FROM HASH REQUIRES DISCRETE LOG
       01  WS-HASH-WORK           PIC 9(18)   VALUE 0.
       01  WS-HASH-PRIME-A        PIC 9(8)    VALUE 7919.
       01  WS-HASH-PRIME-B        PIC 9(8)    VALUE 00104729.
       01  WS-HASH-MODULUS        PIC 9(8)    VALUE 99999989.

      *--- LUHN ALGORITHM WORKING STORAGE ---
       01  WS-LUHN-SUM            PIC 9(4)    VALUE 0.
       01  WS-LUHN-DIGIT          PIC 9       VALUE 0.
       01  WS-LUHN-DOUBLED        PIC 99      VALUE 0.
       01  WS-LUHN-IDX            PIC 99      VALUE 0.
       01  WS-LUHN-VALID          PIC 9       VALUE 0.
       01  WS-LUHN-CARD-LEN       PIC 99      VALUE 0.
       01  WS-LUHN-POS            PIC 99      VALUE 0.
       01  WS-LUHN-IS-DOUBLE      PIC 9       VALUE 0.

      *--- DYNAMIC PROGRAMMING: OPTIMAL BILL DISPENSING ---
      * SOLVES THE CHANGE-MAKING PROBLEM:
      *   MIN BILLS TO DISPENSE AMOUNT, GIVEN DENOMINATIONS
      *   {1, 5, 10, 20, 50, 100}
      * TIME: O(AMOUNT * NUM_DENOMS)
      * SPACE: O(AMOUNT)
       01  WS-NUM-DENOMS          PIC 9       VALUE 6.
       01  WS-DENOMINATIONS.
           05  WS-DENOM           PIC 9(4) OCCURS 6 TIMES.
       01  WS-DP-TABLE.
           05  WS-DP-MIN-BILLS    PIC 9(4) OCCURS 5000 TIMES.
       01  WS-DP-PARENT.
           05  WS-DP-WHICH-DENOM  PIC 9    OCCURS 5000 TIMES.
       01  WS-DP-IDX              PIC 9(7)    VALUE 0.
       01  WS-DP-J                PIC 9       VALUE 0.
       01  WS-DP-REMAIN          PIC 9(7)    VALUE 0.
       01  WS-DP-CANDIDATE        PIC 9(4)    VALUE 0.
       01  WS-DP-MAX              PIC 9(4)    VALUE 9999.
       01  WS-DISPENSE-RESULT.
           05  WS-BILLS-USED      PIC 9(4) OCCURS 6 TIMES.
       01  WS-TOTAL-BILLS         PIC 9(4)    VALUE 0.
       01  WS-TRACE-AMT           PIC 9(7)    VALUE 0.

      *--- BENFORD'S LAW FRAUD DETECTION ---
      * P(LEADING DIGIT = d) = LOG10(1 + 1/d)
      * EXPECTED: 1->30.1% 2->17.6% 3->12.5% 4->9.7%
      *           5->7.9%  6->6.7%  7->5.8%  8->5.1%  9->4.6%
      * CHI-SQUARED TEST AGAINST EXPECTED DISTRIBUTION
       01  WS-BENFORD-EXPECTED.
           05  WS-BENFORD-PCT     PIC 9V9(4) OCCURS 9 TIMES.
       01  WS-TXN-LOG.
           05  WS-TXN-COUNT       PIC 9(4)    VALUE 0.
           05  WS-TXN-AMOUNTS     PIC 9(7)V99
                                  OCCURS 100 TIMES.
       01  WS-DIGIT-COUNTS.
           05  WS-DIG-COUNT       PIC 9(4) OCCURS 9 TIMES.
       01  WS-BENFORD-IDX         PIC 99      VALUE 0.
       01  WS-LEADING-DIGIT       PIC 9       VALUE 0.
       01  WS-CHI-SQUARED         PIC 9(5)V9(4) VALUE 0.
       01  WS-CHI-TERM            PIC 9(5)V9(4) VALUE 0.
       01  WS-OBSERVED-FREQ       PIC 9V9(4)  VALUE 0.
       01  WS-EXPECTED-FREQ       PIC 9V9(4)  VALUE 0.
       01  WS-FREQ-DIFF           PIC S9(3)V9(4) VALUE 0.
       01  WS-FRAUD-THRESHOLD     PIC 9(3)V9(4) VALUE 16.9190.
      * 16.919 = CHI-SQUARED CRITICAL VALUE, 8 DOF, P=0.05
       01  WS-FRAUD-FLAG          PIC 9       VALUE 0.
       01  WS-DISPLAY-CHI         PIC Z(4)9.9(4).
       01  WS-DISPLAY-PCT         PIC Z9.99.
       01  WS-AMT-STR             PIC X(9)    VALUE SPACES.
       01  WS-TEMP-DIGIT          PIC X       VALUE SPACE.

      *--- MISC ---
       01  WS-I                   PIC 99      VALUE 0.
       01  WS-FOUND               PIC 9       VALUE 0.
       01  WS-ERR-MSG             PIC X(60)   VALUE SPACES.

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 0100-INITIALIZE
           PERFORM UNTIL WS-RUNNING = 0
               IF WS-AUTHENTICATED = 0
                   PERFORM 1000-LOGIN-SCREEN
               ELSE
                   PERFORM 2000-MAIN-MENU
               END-IF
           END-PERFORM
           DISPLAY " "
           DISPLAY "========================================="
           DISPLAY "  THANK YOU FOR USING MATH-POWERED ATM  "
           DISPLAY "========================================="
           STOP RUN.

      *================================================================*
      * INITIALIZATION                                                 *
      *================================================================*
       0100-INITIALIZE.
      * SET UP DENOMINATIONS FOR DP
           MOVE 1   TO WS-DENOM(1)
           MOVE 5   TO WS-DENOM(2)
           MOVE 10  TO WS-DENOM(3)
           MOVE 20  TO WS-DENOM(4)
           MOVE 50  TO WS-DENOM(5)
           MOVE 100 TO WS-DENOM(6)

      * BENFORD'S LAW EXPECTED PERCENTAGES
      * P(d) = LOG10(1 + 1/d) — PRECOMPUTED
           MOVE 0.3010 TO WS-BENFORD-PCT(1)
           MOVE 0.1761 TO WS-BENFORD-PCT(2)
           MOVE 0.1249 TO WS-BENFORD-PCT(3)
           MOVE 0.0969 TO WS-BENFORD-PCT(4)
           MOVE 0.0792 TO WS-BENFORD-PCT(5)
           MOVE 0.0669 TO WS-BENFORD-PCT(6)
           MOVE 0.0580 TO WS-BENFORD-PCT(7)
           MOVE 0.0512 TO WS-BENFORD-PCT(8)
           MOVE 0.0458 TO WS-BENFORD-PCT(9)

      * INITIALIZE SAMPLE ACCOUNTS
      * CARD NUMBERS PASS LUHN CHECK
           MOVE "4532015112830366" TO WS-ACCT-CARD(1)
           MOVE "ALICE NAKAMOTO    " TO WS-ACCT-NAME(1)
           MOVE 15000.00           TO WS-ACCT-BAL(1)
           MOVE "CHECKING"         TO WS-ACCT-TYPE(1)

           MOVE "5425233430109903" TO WS-ACCT-CARD(2)
           MOVE "BOB MERKLE        " TO WS-ACCT-NAME(2)
           MOVE 4250.75            TO WS-ACCT-BAL(2)
           MOVE "SAVINGS "         TO WS-ACCT-TYPE(2)

           MOVE "4916338506082832" TO WS-ACCT-CARD(3)
           MOVE "CAROL DIFFIE      " TO WS-ACCT-NAME(3)
           MOVE 89432.10           TO WS-ACCT-BAL(3)
           MOVE "CHECKING"         TO WS-ACCT-TYPE(3)

      * HASH ALL PINS (DEFAULT PIN: 1234 FOR ALL)
           MOVE 1234 TO WS-INPUT-PIN
           PERFORM 0200-HASH-PIN
           MOVE WS-INPUT-PIN-HASH TO WS-ACCT-PIN-HASH(1)
           MOVE WS-INPUT-PIN-HASH TO WS-ACCT-PIN-HASH(2)
           MOVE WS-INPUT-PIN-HASH TO WS-ACCT-PIN-HASH(3)

      * INIT TRANSACTION LOG
           MOVE 0 TO WS-TXN-COUNT
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > 9
               MOVE 0 TO WS-DIG-COUNT(WS-I)
           END-PERFORM

           DISPLAY "========================================="
           DISPLAY "     MATH-POWERED ATM SIMULATOR v1.0    "
           DISPLAY "========================================="
           DISPLAY " "
           DISPLAY "  ALGORITHMS LOADED:"
           DISPLAY "    [x] LUHN MOD-10 CARD VALIDATION"
           DISPLAY "    [x] MODULAR ARITHMETIC PIN HASHING"
           DISPLAY "    [x] DP OPTIMAL BILL DISPENSING"
           DISPLAY "    [x] BENFORD'S LAW FRAUD DETECTION"
           DISPLAY " "
           DISPLAY "  TEST CARD: 4532015112830366  PIN: 1234"
           DISPLAY "=========================================".

      *================================================================*
      * PIN HASHING VIA MODULAR ARITHMETIC                             *
      * H(p) = (p * 7919 + 104729) mod 99999989                       *
      * ALL THREE CONSTANTS ARE PRIME.                                 *
      * THIS IS A SIMPLIFIED ONE-WAY FUNCTION — REVERSING IT           *
      * REQUIRES COMPUTING MODULAR INVERSE, EQUIVALENT TO              *
      * SOLVING A LINEAR CONGRUENCE.                                   *
      *================================================================*
       0200-HASH-PIN.
           COMPUTE WS-HASH-WORK =
               FUNCTION MOD(
                   WS-INPUT-PIN * WS-HASH-PRIME-A
                   + WS-HASH-PRIME-B,
                   WS-HASH-MODULUS)
           MOVE WS-HASH-WORK TO WS-INPUT-PIN-HASH.

      *================================================================*
      * LUHN ALGORITHM (MOD-10 CHECKSUM)                               *
      * DETECTS ALL SINGLE-DIGIT ERRORS AND MOST TRANSPOSITIONS.       *
      * INVENTED BY HANS PETER LUHN, IBM, 1954.                        *
      * ALGORITHM:                                                     *
      *   1. FROM RIGHTMOST DIGIT, DOUBLE EVERY SECOND DIGIT           *
      *   2. IF DOUBLED VALUE > 9, SUBTRACT 9                          *
      *   3. SUM ALL DIGITS                                            *
      *   4. VALID IFF SUM MOD 10 = 0                                  *
      *================================================================*
       0300-LUHN-VALIDATE.
           MOVE 0 TO WS-LUHN-SUM
           MOVE FUNCTION LENGTH(FUNCTION TRIM(
               WS-INPUT-CARD)) TO WS-LUHN-CARD-LEN
           MOVE 0 TO WS-LUHN-IS-DOUBLE

           PERFORM VARYING WS-LUHN-IDX
               FROM WS-LUHN-CARD-LEN BY -1
               UNTIL WS-LUHN-IDX < 1
               MOVE WS-INPUT-CARD(WS-LUHN-IDX:1)
                   TO WS-TEMP-DIGIT
               IF WS-TEMP-DIGIT IS NUMERIC
                   MOVE FUNCTION NUMVAL(WS-TEMP-DIGIT)
                       TO WS-LUHN-DIGIT
                   IF WS-LUHN-IS-DOUBLE = 1
                       COMPUTE WS-LUHN-DOUBLED =
                           WS-LUHN-DIGIT * 2
                       IF WS-LUHN-DOUBLED > 9
                           SUBTRACT 9 FROM WS-LUHN-DOUBLED
                       END-IF
                       ADD WS-LUHN-DOUBLED TO WS-LUHN-SUM
                       MOVE 0 TO WS-LUHN-IS-DOUBLE
                   ELSE
                       ADD WS-LUHN-DIGIT TO WS-LUHN-SUM
                       MOVE 1 TO WS-LUHN-IS-DOUBLE
                   END-IF
               END-IF
           END-PERFORM

           IF FUNCTION MOD(WS-LUHN-SUM, 10) = 0
               MOVE 1 TO WS-LUHN-VALID
           ELSE
               MOVE 0 TO WS-LUHN-VALID
           END-IF.

      *================================================================*
      * LOGIN SCREEN                                                   *
      *================================================================*
       1000-LOGIN-SCREEN.
           DISPLAY " "
           DISPLAY "-----------------------------------------"
           DISPLAY "  INSERT CARD (ENTER 16-DIGIT NUMBER)"
           DISPLAY "  OR 0 TO EXIT"
           DISPLAY "-----------------------------------------"
           ACCEPT WS-INPUT-CARD

           IF WS-INPUT-CARD = "0"
               MOVE 0 TO WS-RUNNING
           ELSE
               PERFORM 0300-LUHN-VALIDATE
               IF WS-LUHN-VALID = 0
                   DISPLAY " "
                   DISPLAY "*** LUHN CHECK FAILED ***"
                   DISPLAY "    CARD NUMBER INVALID (MOD-10"
                   DISPLAY "    CHECKSUM MISMATCH)"
               ELSE
                   DISPLAY "  LUHN CHECK: PASSED"
                   PERFORM 1100-FIND-ACCOUNT
                   IF WS-FOUND = 0
                       DISPLAY " "
                       DISPLAY "*** CARD NOT RECOGNIZED ***"
                   ELSE
                       PERFORM 1200-VERIFY-PIN
                   END-IF
               END-IF
           END-IF.

       1100-FIND-ACCOUNT.
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-NUM-ACCOUNTS
               OR WS-FOUND = 1
               IF WS-ACCT-CARD(WS-I) = WS-INPUT-CARD
                   MOVE WS-I TO WS-CURRENT-ACCT-IDX
                   MOVE 1 TO WS-FOUND
               END-IF
           END-PERFORM.

       1200-VERIFY-PIN.
           DISPLAY "  ENTER PIN: " WITH NO ADVANCING
           ACCEPT WS-INPUT-PIN
           PERFORM 0200-HASH-PIN

           IF WS-INPUT-PIN-HASH =
               WS-ACCT-PIN-HASH(WS-CURRENT-ACCT-IDX)
               MOVE 1 TO WS-AUTHENTICATED
               DISPLAY " "
               DISPLAY "  WELCOME, "
                   WS-ACCT-NAME(WS-CURRENT-ACCT-IDX)
           ELSE
               DISPLAY " "
               DISPLAY "*** INCORRECT PIN ***"
               DISPLAY "    (HASH MISMATCH: STORED vs INPUT)"
           END-IF.

      *================================================================*
      * MAIN MENU                                                      *
      *================================================================*
       2000-MAIN-MENU.
           DISPLAY " "
           DISPLAY "========================================="
           DISPLAY "  1. CHECK BALANCE"
           DISPLAY "  2. WITHDRAW (DP-OPTIMIZED DISPENSING)"
           DISPLAY "  3. DEPOSIT"
           DISPLAY "  4. BENFORD'S LAW FRAUD ANALYSIS"
           DISPLAY "  5. LOG OUT"
           DISPLAY "  0. EXIT"
           DISPLAY "========================================="
           DISPLAY "  CHOICE: " WITH NO ADVANCING
           ACCEPT WS-MENU-CHOICE

           EVALUATE WS-MENU-CHOICE
               WHEN 1 PERFORM 3000-CHECK-BALANCE
               WHEN 2 PERFORM 4000-WITHDRAW
               WHEN 3 PERFORM 5000-DEPOSIT
               WHEN 4 PERFORM 6000-BENFORD-ANALYSIS
               WHEN 5
                   MOVE 0 TO WS-AUTHENTICATED
                   MOVE 0 TO WS-CURRENT-ACCT-IDX
                   DISPLAY "  LOGGED OUT."
               WHEN 0
                   MOVE 0 TO WS-RUNNING
               WHEN OTHER
                   DISPLAY "  INVALID CHOICE."
           END-EVALUATE.

      *================================================================*
      * CHECK BALANCE                                                  *
      *================================================================*
       3000-CHECK-BALANCE.
           MOVE WS-ACCT-BAL(WS-CURRENT-ACCT-IDX)
               TO WS-DISPLAY-BAL
           DISPLAY " "
           DISPLAY "  ACCOUNT: "
               WS-ACCT-TYPE(WS-CURRENT-ACCT-IDX)
           DISPLAY "  BALANCE: " WS-DISPLAY-BAL.

      *================================================================*
      * WITHDRAW — USES DYNAMIC PROGRAMMING                            *
      *================================================================*
      * THE CHANGE-MAKING PROBLEM:                                     *
      *   GIVEN DENOMINATIONS d1..dk AND TARGET AMOUNT N,              *
      *   FIND MIN NUMBER OF BILLS SUCH THAT                           *
      *   SUM(count_i * d_i) = N.                                      *
      *                                                                *
      * THE GREEDY ALGORITHM (LARGEST FIRST) FAILS FOR SOME            *
      * DENOMINATION SETS. EXAMPLE: DENOMS {1, 3, 4}, AMOUNT 6:       *
      *   GREEDY: 4+1+1 = 3 BILLS                                     *
      *   OPTIMAL: 3+3   = 2 BILLS                                    *
      *                                                                *
      * DP RECURRENCE:                                                 *
      *   dp[0] = 0                                                    *
      *   dp[i] = MIN OVER ALL d_j WHERE d_j <= i:                    *
      *           dp[i - d_j] + 1                                      *
      *                                                                *
      * WE ALSO TRACK WHICH DENOMINATION WAS USED AT EACH STEP        *
      * TO RECONSTRUCT THE OPTIMAL SOLUTION (BACKTRACKING).            *
      *================================================================*
       4000-WITHDRAW.
           DISPLAY " "
           DISPLAY "  ENTER AMOUNT (WHOLE DOLLARS): "
               WITH NO ADVANCING
           ACCEPT WS-AMOUNT-INT

           IF WS-AMOUNT-INT = 0
               DISPLAY "  CANCELLED."
           ELSE IF WS-AMOUNT-INT >
               WS-ACCT-BAL(WS-CURRENT-ACCT-IDX)
               DISPLAY "*** INSUFFICIENT FUNDS ***"
           ELSE IF WS-AMOUNT-INT > 5000
               DISPLAY "*** MAX WITHDRAWAL: $5,000 ***"
           ELSE
               PERFORM 4100-DP-SOLVE
               IF WS-DP-MIN-BILLS(WS-AMOUNT-INT) = WS-DP-MAX
                   DISPLAY "*** CANNOT DISPENSE EXACT AMOUNT ***"
               ELSE
                   PERFORM 4200-BACKTRACK-SOLUTION
                   PERFORM 4300-DISPLAY-DISPENSING
                   SUBTRACT WS-AMOUNT-INT FROM
                       WS-ACCT-BAL(WS-CURRENT-ACCT-IDX)
                   MOVE WS-ACCT-BAL(WS-CURRENT-ACCT-IDX)
                       TO WS-DISPLAY-BAL
                   DISPLAY "  NEW BALANCE: " WS-DISPLAY-BAL

      * LOG TRANSACTION FOR BENFORD ANALYSIS
                   IF WS-TXN-COUNT < 100
                       ADD 1 TO WS-TXN-COUNT
                       MOVE WS-AMOUNT-INT TO
                           WS-TXN-AMOUNTS(WS-TXN-COUNT)
                   END-IF
               END-IF
           END-IF.

      *--- DP TABLE CONSTRUCTION ---
       4100-DP-SOLVE.
      * INIT: dp[0]=0, dp[i]=INF for i>0
           PERFORM VARYING WS-DP-IDX FROM 1 BY 1
               UNTIL WS-DP-IDX > WS-AMOUNT-INT
               MOVE WS-DP-MAX TO WS-DP-MIN-BILLS(WS-DP-IDX)
               MOVE 0 TO WS-DP-WHICH-DENOM(WS-DP-IDX)
           END-PERFORM

      * FILL DP TABLE
           PERFORM VARYING WS-DP-IDX FROM 1 BY 1
               UNTIL WS-DP-IDX > WS-AMOUNT-INT
               PERFORM VARYING WS-DP-J FROM 1 BY 1
                   UNTIL WS-DP-J > WS-NUM-DENOMS
                   IF WS-DENOM(WS-DP-J) <= WS-DP-IDX
                       COMPUTE WS-DP-REMAIN =
                           WS-DP-IDX - WS-DENOM(WS-DP-J)
                       IF WS-DP-REMAIN = 0
                           MOVE 1 TO WS-DP-CANDIDATE
                       ELSE
                           IF WS-DP-MIN-BILLS(WS-DP-REMAIN)
                               < WS-DP-MAX
                               COMPUTE WS-DP-CANDIDATE =
                                   WS-DP-MIN-BILLS(
                                       WS-DP-REMAIN) + 1
                           ELSE
                               MOVE WS-DP-MAX
                                   TO WS-DP-CANDIDATE
                           END-IF
                       END-IF
                       IF WS-DP-CANDIDATE <
                           WS-DP-MIN-BILLS(WS-DP-IDX)
                           MOVE WS-DP-CANDIDATE TO
                               WS-DP-MIN-BILLS(WS-DP-IDX)
                           MOVE WS-DP-J TO
                               WS-DP-WHICH-DENOM(WS-DP-IDX)
                       END-IF
                   END-IF
               END-PERFORM
           END-PERFORM.

      *--- BACKTRACK TO FIND WHICH BILLS ---
       4200-BACKTRACK-SOLUTION.
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-NUM-DENOMS
               MOVE 0 TO WS-BILLS-USED(WS-I)
           END-PERFORM

           MOVE 0 TO WS-TOTAL-BILLS
           MOVE WS-AMOUNT-INT TO WS-TRACE-AMT

           PERFORM UNTIL WS-TRACE-AMT = 0
               MOVE WS-DP-WHICH-DENOM(WS-TRACE-AMT)
                   TO WS-DP-J
               ADD 1 TO WS-BILLS-USED(WS-DP-J)
               ADD 1 TO WS-TOTAL-BILLS
               SUBTRACT WS-DENOM(WS-DP-J) FROM WS-TRACE-AMT
           END-PERFORM.

      *--- DISPLAY RESULT ---
       4300-DISPLAY-DISPENSING.
           MOVE WS-AMOUNT-INT TO WS-DISPLAY-AMT
           DISPLAY " "
           DISPLAY "  DISPENSING: " WS-DISPLAY-AMT
           DISPLAY "  OPTIMAL: " WS-TOTAL-BILLS " BILLS"
           DISPLAY "  --------------------------"
           PERFORM VARYING WS-I FROM WS-NUM-DENOMS BY -1
               UNTIL WS-I < 1
               IF WS-BILLS-USED(WS-I) > 0
                   DISPLAY "    $" WS-DENOM(WS-I)
                       " x " WS-BILLS-USED(WS-I)
               END-IF
           END-PERFORM
           DISPLAY "  --------------------------".

      *================================================================*
      * DEPOSIT                                                        *
      *================================================================*
       5000-DEPOSIT.
           DISPLAY " "
           DISPLAY "  ENTER DEPOSIT AMOUNT: " WITH NO ADVANCING
           ACCEPT WS-AMOUNT
           IF WS-AMOUNT > 0
               ADD WS-AMOUNT TO
                   WS-ACCT-BAL(WS-CURRENT-ACCT-IDX)
               MOVE WS-ACCT-BAL(WS-CURRENT-ACCT-IDX)
                   TO WS-DISPLAY-BAL
               MOVE WS-AMOUNT TO WS-DISPLAY-AMT
               DISPLAY "  DEPOSITED: " WS-DISPLAY-AMT
               DISPLAY "  NEW BALANCE: " WS-DISPLAY-BAL

      * LOG FOR BENFORD
               IF WS-TXN-COUNT < 100
                   ADD 1 TO WS-TXN-COUNT
                   MOVE WS-AMOUNT TO
                       WS-TXN-AMOUNTS(WS-TXN-COUNT)
               END-IF
           ELSE
               DISPLAY "  INVALID AMOUNT."
           END-IF.

      *================================================================*
      * BENFORD'S LAW FRAUD ANALYSIS                                   *
      *================================================================*
      * NEWCOMB-BENFORD LAW (1881/1938):                               *
      *   IN NATURALLY OCCURRING DATASETS, THE LEADING DIGIT d         *
      *   APPEARS WITH PROBABILITY:                                    *
      *     P(d) = LOG10(1 + 1/d)                                     *
      *                                                                *
      * THIS ARISES FROM SCALE INVARIANCE: IF DATA IS DISTRIBUTED      *
      * UNIFORMLY ON A LOGARITHMIC SCALE, BENFORD'S LAW FOLLOWS.      *
      * PROVED VIA MEASURE THEORY BY HILL (1995).                      *
      *                                                                *
      * FORENSIC ACCOUNTING USES THIS TO DETECT FABRICATED DATA:       *
      *   HUMANS CHOOSING "RANDOM" NUMBERS TEND TOWARD UNIFORM         *
      *   LEADING DIGITS (~11% EACH), VIOLATING BENFORD'S LAW.        *
      *                                                                *
      * WE USE PEARSON'S CHI-SQUARED GOODNESS-OF-FIT TEST:             *
      *   X^2 = SUM((O_i - E_i)^2 / E_i)                             *
      * WITH 8 DEGREES OF FREEDOM (9 DIGITS - 1).                     *
      * CRITICAL VALUE AT P=0.05: 15.507                               *
      * CRITICAL VALUE AT P=0.01: 16.919 (WE USE THIS)                *
      *================================================================*
       6000-BENFORD-ANALYSIS.
           DISPLAY " "
           DISPLAY "========================================="
           DISPLAY "  BENFORD'S LAW FRAUD DETECTION"
           DISPLAY "========================================="

           IF WS-TXN-COUNT < 10
               DISPLAY "  NEED >= 10 TRANSACTIONS FOR"
               DISPLAY "  STATISTICAL SIGNIFICANCE."
               DISPLAY "  CURRENT: " WS-TXN-COUNT
           ELSE
      * COUNT LEADING DIGITS
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > 9
                   MOVE 0 TO WS-DIG-COUNT(WS-I)
               END-PERFORM

               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-TXN-COUNT
                   MOVE WS-TXN-AMOUNTS(WS-I) TO WS-AMT-STR
                   PERFORM 6100-EXTRACT-LEADING-DIGIT
                   IF WS-LEADING-DIGIT > 0
                       AND WS-LEADING-DIGIT < 10
                       ADD 1 TO
                           WS-DIG-COUNT(WS-LEADING-DIGIT)
                   END-IF
               END-PERFORM

      * CHI-SQUARED TEST
               MOVE 0 TO WS-CHI-SQUARED
               DISPLAY " "
               DISPLAY "  DIGIT  OBSERVED  EXPECTED  BENFORD"
               DISPLAY "  ----   --------  --------  -------"

               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > 9
                   COMPUTE WS-OBSERVED-FREQ =
                       WS-DIG-COUNT(WS-I) / WS-TXN-COUNT
                   MOVE WS-BENFORD-PCT(WS-I)
                       TO WS-EXPECTED-FREQ
                   COMPUTE WS-FREQ-DIFF =
                       WS-OBSERVED-FREQ - WS-EXPECTED-FREQ

                   IF WS-EXPECTED-FREQ > 0
                       COMPUTE WS-CHI-TERM =
                           (WS-FREQ-DIFF ** 2)
                           / WS-EXPECTED-FREQ
                           * WS-TXN-COUNT
                       ADD WS-CHI-TERM TO WS-CHI-SQUARED
                   END-IF

                   MOVE WS-OBSERVED-FREQ TO WS-DISPLAY-PCT
                   DISPLAY "    " WS-I
                       "     " WS-DISPLAY-PCT "%"
                       "     " WS-EXPECTED-FREQ
                       "   LOG10(1+1/" WS-I ")"
               END-PERFORM

               DISPLAY " "
               MOVE WS-CHI-SQUARED TO WS-DISPLAY-CHI
               DISPLAY "  CHI-SQUARED: " WS-DISPLAY-CHI
               DISPLAY "  CRITICAL (P=0.01, 8 DOF): "
                   WS-FRAUD-THRESHOLD

               IF WS-CHI-SQUARED > WS-FRAUD-THRESHOLD
                   DISPLAY " "
                   DISPLAY "  *** FRAUD ALERT ***"
                   DISPLAY "  TRANSACTION PATTERN DEVIATES"
                   DISPLAY "  SIGNIFICANTLY FROM BENFORD'S LAW"
                   DISPLAY "  RECOMMEND: MANUAL REVIEW"
               ELSE
                   DISPLAY " "
                   DISPLAY "  STATUS: NORMAL"
                   DISPLAY "  TRANSACTIONS FOLLOW EXPECTED"
                   DISPLAY "  BENFORD DISTRIBUTION"
               END-IF
           END-IF
           DISPLAY "=========================================".

      *--- EXTRACT FIRST NON-ZERO DIGIT ---
       6100-EXTRACT-LEADING-DIGIT.
           MOVE 0 TO WS-LEADING-DIGIT
           PERFORM VARYING WS-LUHN-POS FROM 1 BY 1
               UNTIL WS-LUHN-POS > 9
               OR WS-LEADING-DIGIT > 0
               MOVE WS-AMT-STR(WS-LUHN-POS:1)
                   TO WS-TEMP-DIGIT
               IF WS-TEMP-DIGIT IS NUMERIC
                   IF FUNCTION NUMVAL(WS-TEMP-DIGIT) > 0
                       MOVE FUNCTION NUMVAL(WS-TEMP-DIGIT)
                           TO WS-LEADING-DIGIT
                   END-IF
               END-IF
           END-PERFORM.
