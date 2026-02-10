;; CreditX - Decentralized Credit Union Smart Contract
;; A comprehensive savings and lending platform on Stacks blockchain

;; ===== CONSTANTS =====

;; Error codes
(define-constant ERR-NOT-AUTHORIZED u100)
(define-constant ERR-ALREADY-MEMBER u101)
(define-constant ERR-NOT-MEMBER u102)
(define-constant ERR-INSUFFICIENT-FUNDS u103)
(define-constant ERR-INVALID-AMOUNT u104)
(define-constant ERR-LOAN-EXISTS u105)
(define-constant ERR-NO-LOAN u106)
(define-constant ERR-LOAN-OVERDUE u107)
(define-constant ERR-INSUFFICIENT-COLLATERAL u108)
(define-constant ERR-INVALID-RATE u109)
(define-constant ERR-CONTRACT-PAUSED u110)
(define-constant ERR-WITHDRAWAL-TOO-LARGE u111)
(define-constant ERR-LOAN-NOT-OVERDUE u112)

;; System constants
(define-constant MINIMUM-DEPOSIT u1000000) ;; 1 STX in microSTX
(define-constant COLLATERAL-RATIO u150) ;; 150% collateralization required
(define-constant MAX-LOAN-TERM u31536000) ;; 1 year in seconds
(define-constant DEFAULT-LOAN-TERM u15552000) ;; 180 days in seconds
(define-constant BASIS-POINTS u10000) ;; For percentage calculations
(define-constant SECONDS-PER-YEAR u31536000)
(define-constant MAX-INTEREST-RATE u5000) ;; 50% max APR

;; ===== DATA VARIABLES =====

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Interest rates (in basis points, e.g., 500 = 5%)
(define-data-var deposit-interest-rate uint u300) ;; 3% APR
(define-data-var loan-interest-rate uint u800) ;; 8% APR

;; Treasury balance
(define-data-var treasury-balance uint u0)

;; Contract pause status
(define-data-var contract-paused bool false)

;; Total members count
(define-data-var total-members uint u0)

;; Total deposits and loans outstanding
(define-data-var total-deposits uint u0)
(define-data-var total-loans uint u0)

;; ===== DATA MAPS =====

;; Member information
(define-map members 
  principal 
  {
    balance: uint,           ;; Total balance including deposits and interest
    deposit-amount: uint,    ;; Original deposit amount
    join-date: uint,        ;; Block height when joined
    last-interest-update: uint, ;; Last time interest was calculated
    is-active: bool         ;; Member status
  }
)

;; Active loans
(define-map loans 
  principal 
  {
    amount: uint,           ;; Loan principal amount
    interest-rate: uint,    ;; APR in basis points
    origination-date: uint, ;; When loan was created
    due-date: uint,         ;; When loan must be repaid
    collateral-amount: uint, ;; Amount of deposit used as collateral
    is-active: bool         ;; Loan status
  }
)

;; Member transaction history (simplified)
(define-map transaction-count principal uint)

;; ===== PRIVATE FUNCTIONS =====

;; Calculate simple interest: principal * rate * time / (BASIS_POINTS * SECONDS_PER_YEAR)
(define-private (calculate-interest (principal uint) (rate uint) (time-seconds uint))
  (/ (* (* principal rate) time-seconds) (* BASIS-POINTS SECONDS-PER-YEAR))
)

;; Update member's earned interest
(define-private (update-member-interest (member principal))
  (match (map-get? members member)
    member-data
    (let (
      (current-block stacks-block-height)
      (time-elapsed (- current-block (get last-interest-update member-data)))
      (interest-earned (calculate-interest 
                         (get deposit-amount member-data) 
                         (var-get deposit-interest-rate) 
                         time-elapsed))
      (new-balance (+ (get balance member-data) interest-earned))
    )
      (map-set members member
        (merge member-data {
          balance: new-balance,
          last-interest-update: current-block
        })
      )
      (ok new-balance)
    )
    (err ERR-NOT-MEMBER)
  )
)

;; Validate amount is positive
(define-private (is-valid-amount (amount uint))
  (> amount u0)
)

;; Check if contract is not paused
(define-private (contract-not-paused)
  (not (var-get contract-paused))
)

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Calculate loan collateral requirement
(define-private (calculate-required-collateral (loan-amount uint))
  (/ (* loan-amount COLLATERAL-RATIO) u100)
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get member information
(define-read-only (get-member (member principal))
  (map-get? members member)
)

;; Get loan information
(define-read-only (get-loan (member principal))
  (map-get? loans member)
)

;; Get current deposit interest rate
(define-read-only (get-deposit-rate)
  (var-get deposit-interest-rate)
)

;; Get current loan interest rate
(define-read-only (get-loan-rate)
  (var-get loan-interest-rate)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Get total members
(define-read-only (get-total-members)
  (var-get total-members)
)

;; Get total deposits
(define-read-only (get-total-deposits)
  (var-get total-deposits)
)

;; Get total outstanding loans
(define-read-only (get-total-loans)
  (var-get total-loans)
)

;; Calculate potential interest earned
(define-read-only (calculate-potential-interest (principal uint) (rate uint) (days uint))
  (let (
    (time-seconds (* days u86400)) ;; Convert days to seconds
  )
    (calculate-interest principal rate time-seconds)
  )
)

;; Check if member has sufficient balance for withdrawal
(define-read-only (can-withdraw (member principal) (amount uint))
  (match (map-get? members member)
    member-data
    (and 
      (get is-active member-data)
      (>= (get balance member-data) amount)
    )
    false
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Register as a new member with initial deposit
(define-public (register-member (initial-deposit uint))
  (begin
    ;; Check contract not paused
    (asserts! (contract-not-paused) (err ERR-CONTRACT-PAUSED))
    
    ;; Validate deposit amount
    (asserts! (>= initial-deposit MINIMUM-DEPOSIT) (err ERR-INVALID-AMOUNT))
    
    ;; Check if already a member
    (asserts! (is-none (map-get? members tx-sender)) (err ERR-ALREADY-MEMBER))
    
    ;; Transfer deposit to contract
    (try! (stx-transfer? initial-deposit tx-sender (as-contract tx-sender)))
    
    ;; Register member
    (map-set members tx-sender {
      balance: initial-deposit,
      deposit-amount: initial-deposit,
      join-date: stacks-block-height,
      last-interest-update: stacks-block-height,
      is-active: true
    })
    
    ;; Update totals
    (var-set total-members (+ (var-get total-members) u1))
    (var-set total-deposits (+ (var-get total-deposits) initial-deposit))
    
    ;; Initialize transaction count
    (map-set transaction-count tx-sender u1)
    
    (ok initial-deposit)
  )
)

;; Make additional deposit
(define-public (deposit (amount uint))
  (begin
    ;; Check contract not paused
    (asserts! (contract-not-paused) (err ERR-CONTRACT-PAUSED))
    
    ;; Validate amount
    (asserts! (is-valid-amount amount) (err ERR-INVALID-AMOUNT))
    
    ;; Check if member exists
    (asserts! (is-some (map-get? members tx-sender)) (err ERR-NOT-MEMBER))
    
    ;; Update interest before deposit
    (try! (update-member-interest tx-sender))
    
    ;; Transfer funds to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update member data
    (match (map-get? members tx-sender)
      member-data
      (begin
        (map-set members tx-sender
          (merge member-data {
            balance: (+ (get balance member-data) amount),
            deposit-amount: (+ (get deposit-amount member-data) amount)
          })
        )
        
        ;; Update totals
        (var-set total-deposits (+ (var-get total-deposits) amount))
        
        ;; Increment transaction count
        (match (map-get? transaction-count tx-sender)
          count (map-set transaction-count tx-sender (+ count u1))
          (map-set transaction-count tx-sender u1)
        )
        
        (ok (+ (get balance member-data) amount))
      )
      (err ERR-NOT-MEMBER)
    )
  )
)

;; Withdraw funds from account
(define-public (withdraw (amount uint))
  (begin
    ;; Check contract not paused
    (asserts! (contract-not-paused) (err ERR-CONTRACT-PAUSED))
    
    ;; Validate amount
    (asserts! (is-valid-amount amount) (err ERR-INVALID-AMOUNT))
    
    ;; Update interest before withdrawal
    (try! (update-member-interest tx-sender))
    
    ;; Check member exists and has sufficient balance
    (match (map-get? members tx-sender)
      member-data
      (begin
        (asserts! (get is-active member-data) (err ERR-NOT-MEMBER))
        (asserts! (>= (get balance member-data) amount) (err ERR-INSUFFICIENT-FUNDS))
        
        ;; Check if member has active loan - can't withdraw collateral
        (match (map-get? loans tx-sender)
          loan-data
          (if (get is-active loan-data)
            (let (
              (available-for-withdrawal (- (get balance member-data) (get collateral-amount loan-data)))
            )
              (asserts! (>= available-for-withdrawal amount) (err ERR-WITHDRAWAL-TOO-LARGE))
              true
            )
            true
          )
          true
        )
        
        ;; Process withdrawal
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        
        ;; Update member balance
        (map-set members tx-sender
          (merge member-data {
            balance: (- (get balance member-data) amount)
          })
        )
        
        ;; Update totals
        (var-set total-deposits (- (var-get total-deposits) amount))
        
        (ok (- (get balance member-data) amount))
      )
      (err ERR-NOT-MEMBER)
    )
  )
)

;; Apply for a loan
(define-public (apply-for-loan (loan-amount uint))
  (begin
    ;; Check contract not paused
    (asserts! (contract-not-paused) (err ERR-CONTRACT-PAUSED))
    
    ;; Validate loan amount
    (asserts! (is-valid-amount loan-amount) (err ERR-INVALID-AMOUNT))
    
    ;; Check if member exists
    (asserts! (is-some (map-get? members tx-sender)) (err ERR-NOT-MEMBER))
    
    ;; Check no existing active loan
    (match (map-get? loans tx-sender)
      existing-loan
      (asserts! (not (get is-active existing-loan)) (err ERR-LOAN-EXISTS))
      true
    )
    
    ;; Update member interest
    (try! (update-member-interest tx-sender))
    
    ;; Check sufficient collateral
    (match (map-get? members tx-sender)
      member-data
      (let (
        (required-collateral (calculate-required-collateral loan-amount))
        (current-balance (get balance member-data))
        (due-date (+ stacks-block-height DEFAULT-LOAN-TERM))
      )
        (asserts! (>= current-balance required-collateral) (err ERR-INSUFFICIENT-COLLATERAL))
        
        ;; Create loan
        (map-set loans tx-sender {
          amount: loan-amount,
          interest-rate: (var-get loan-interest-rate),
          origination-date: stacks-block-height,
          due-date: due-date,
          collateral-amount: required-collateral,
          is-active: true
        })
        
        ;; Transfer loan amount to member
        (try! (as-contract (stx-transfer? loan-amount tx-sender tx-sender)))
        
        ;; Update treasury (loan comes from treasury)
        (var-set treasury-balance (+ (var-get treasury-balance) loan-amount))
        
        ;; Update total loans
        (var-set total-loans (+ (var-get total-loans) loan-amount))
        
        (ok loan-amount)
      )
      (err ERR-NOT-MEMBER)
    )
  )
)

;; Repay loan
(define-public (repay-loan (payment-amount uint))
  (begin
    ;; Check contract not paused
    (asserts! (contract-not-paused) (err ERR-CONTRACT-PAUSED))
    
    ;; Validate payment amount
    (asserts! (is-valid-amount payment-amount) (err ERR-INVALID-AMOUNT))
    
    ;; Check if loan exists
    (match (map-get? loans tx-sender)
      loan-data
      (begin
        (asserts! (get is-active loan-data) (err ERR-NO-LOAN))
        
        ;; Calculate total amount owed (principal + interest)
        (let (
          (time-elapsed (- stacks-block-height (get origination-date loan-data)))
          (interest-owed (calculate-interest 
                           (get amount loan-data) 
                           (get interest-rate loan-data) 
                           time-elapsed))
          (total-owed (+ (get amount loan-data) interest-owed))
        )
          
          ;; If payment covers full amount, close loan
          (if (>= payment-amount total-owed)
            (begin
              ;; Transfer payment to contract
              (try! (stx-transfer? total-owed tx-sender (as-contract tx-sender)))
              
              ;; Close loan and release collateral
              (map-set loans tx-sender
                (merge loan-data { is-active: false })
              )
              
              ;; Update treasury
              (var-set treasury-balance (+ (var-get treasury-balance) interest-owed))
              (var-set total-loans (- (var-get total-loans) (get amount loan-data)))
              
              (ok total-owed)
            )
            ;; Partial payment
            (begin
              (try! (stx-transfer? payment-amount tx-sender (as-contract tx-sender)))
              (var-set treasury-balance (+ (var-get treasury-balance) payment-amount))
              (ok payment-amount)
            )
          )
        )
      )
      (err ERR-NO-LOAN)
    )
  )
)

;; ===== ADMIN FUNCTIONS =====

;; Set deposit interest rate
(define-public (set-deposit-rate (new-rate uint))
  (begin
    (asserts! (is-contract-owner) (err ERR-NOT-AUTHORIZED))
    (asserts! (<= new-rate MAX-INTEREST-RATE) (err ERR-INVALID-RATE))
    (var-set deposit-interest-rate new-rate)
    (ok new-rate)
  )
)

;; Set loan interest rate
(define-public (set-loan-rate (new-rate uint))
  (begin
    (asserts! (is-contract-owner) (err ERR-NOT-AUTHORIZED))
    (asserts! (<= new-rate MAX-INTEREST-RATE) (err ERR-INVALID-RATE))
    (var-set loan-interest-rate new-rate)
    (ok new-rate)
  )
)

;; Emergency pause contract
(define-public (emergency-pause)
  (begin
    (asserts! (is-contract-owner) (err ERR-NOT-AUTHORIZED))
    (var-set contract-paused true)
    (ok true)
  )
)

;; Resume contract operations
(define-public (resume-operations)
  (begin
    (asserts! (is-contract-owner) (err ERR-NOT-AUTHORIZED))
    (var-set contract-paused false)
    (ok false)
  )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-contract-owner) (err ERR-NOT-AUTHORIZED))
    (var-set contract-owner new-owner)
    (ok new-owner)
  )
)

;; Liquidate overdue loan (admin function for defaults)
(define-public (liquidate-loan (member principal))
  (begin
    (asserts! (is-contract-owner) (err ERR-NOT-AUTHORIZED))
    
    (match (map-get? loans member)
      loan-data
      (begin
        (asserts! (get is-active loan-data) (err ERR-NO-LOAN))
        (asserts! (> stacks-block-height (get due-date loan-data)) (err ERR-LOAN-NOT-OVERDUE))
        
        ;; Liquidate collateral to cover loan
        (match (map-get? members member)
          member-data
          (let (
            (collateral-to-seize (get collateral-amount loan-data))
          )
            ;; Update member balance (seize collateral)
            (map-set members member
              (merge member-data {
                balance: (- (get balance member-data) collateral-to-seize)
              })
            )
            
            ;; Close loan
            (map-set loans member
              (merge loan-data { is-active: false })
            )
            
            ;; Add to treasury
            (var-set treasury-balance (+ (var-get treasury-balance) collateral-to-seize))
            (var-set total-loans (- (var-get total-loans) (get amount loan-data)))
            
            (ok collateral-to-seize)
          )
          (err ERR-NOT-MEMBER)
        )
      )
      (err ERR-NO-LOAN)
    )
  )
)

;; title: credit-union
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

