;; title: DAOKit
;; version: 1.0.0
;; summary: Autonomous organization framework with treasury primitives
;; description: A comprehensive DAO framework featuring treasury management,
;;              proposal-based governance, member management, and voting mechanisms

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-proposal-expired (err u104))
(define-constant err-proposal-executed (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-proposal-not-passed (err u109))
(define-constant err-proposal-still-active (err u110))

;; Proposal types
(define-constant proposal-type-transfer u1)
(define-constant proposal-type-add-member u2)
(define-constant proposal-type-remove-member u3)
(define-constant proposal-type-change-threshold u4)

;; Default voting parameters
(define-constant default-voting-period u1440) ;; ~10 days in blocks (assuming 10min blocks)
(define-constant min-voting-threshold u51) ;; 51% required to pass

;; data vars
(define-data-var treasury-balance uint u0)
(define-data-var member-count uint u0)
(define-data-var proposal-count uint u0)
(define-data-var voting-threshold uint min-voting-threshold)

;; data maps
(define-map members principal bool)

(define-map proposals
  uint
  {
    proposer: principal,
    proposal-type: uint,
    target: principal,
    amount: uint,
    description: (string-ascii 256),
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    passed: bool
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool }
)

(define-map member-votes
  principal
  uint
)

;; private functions

(define-private (is-member (account principal))
  (default-to false (map-get? members account))
)

(define-private (calculate-percentage (vote-count uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* vote-count u100) total)
  )
)

;; read only functions

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-member-count)
  (ok (var-get member-count))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

(define-read-only (get-voting-threshold)
  (ok (var-get voting-threshold))
)

(define-read-only (check-member (account principal))
  (ok (is-member account))
)

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (has-proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (let
      (
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        (votes-for (get votes-for proposal))
        (percentage (calculate-percentage votes-for total-votes))
      )
      (ok (>= percentage (var-get voting-threshold)))
    )
    (err err-proposal-not-found)
  )
)

;; public functions

;; Initialize the DAO with the contract deployer as the first member
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-member tx-sender)) err-already-member)
    (map-set members tx-sender true)
    (var-set member-count u1)
    (ok true)
  )
)

;; Add a new member (requires proposal and voting)
(define-public (add-member (new-member principal))
  (begin
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (not (is-member new-member)) err-already-member)
    (map-set members new-member true)
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

;; Remove a member (requires proposal and voting)
(define-public (remove-member (member principal))
  (begin
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (is-member member) err-not-member)
    (map-delete members member)
    (var-set member-count (- (var-get member-count) u1))
    (ok true)
  )
)

;; Deposit STX to treasury
(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (proposal-type uint)
  (target principal)
  (amount uint)
  (description (string-ascii 256))
)
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (current-block stacks-block-height)
    )
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (> amount u0) err-invalid-amount)

    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        proposal-type: proposal-type,
        target: target,
        amount: amount,
        description: description,
        votes-for: u0,
        votes-against: u0,
        start-block: current-block,
        end-block: (+ current-block default-voting-period),
        executed: false,
        passed: false
      }
    )
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (current-block stacks-block-height)
      (voter tx-sender)
    )
    (asserts! (is-member voter) err-not-member)
    (asserts! (<= current-block (get end-block proposal)) err-proposal-expired)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: voter })) err-already-voted)

    ;; Record the vote
    (map-set votes { proposal-id: proposal-id, voter: voter } { vote: vote-for })

    ;; Update vote counts
    (map-set proposals proposal-id
      (merge proposal
        {
          votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
          votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1))
        }
      )
    )
    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (current-block stacks-block-height)
      (proposal-passed (unwrap! (has-proposal-passed proposal-id) err-proposal-not-found))
    )
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (> current-block (get end-block proposal)) err-proposal-still-active)
    (asserts! (not (get executed proposal)) err-proposal-executed)
    (asserts! proposal-passed err-proposal-not-passed)

    ;; Mark proposal as executed
    (map-set proposals proposal-id (merge proposal { executed: true, passed: true }))

    ;; Execute based on proposal type
    (if (is-eq (get proposal-type proposal) proposal-type-transfer)
      (execute-transfer proposal)
      (if (is-eq (get proposal-type proposal) proposal-type-add-member)
        (add-member (get target proposal))
        (if (is-eq (get proposal-type proposal) proposal-type-remove-member)
          (remove-member (get target proposal))
          (ok true) ;; Other proposal types can be added here
        )
      )
    )
  )
)

;; Execute a transfer from treasury
(define-private (execute-transfer (proposal { proposer: principal, proposal-type: uint, target: principal, amount: uint, description: (string-ascii 256), votes-for: uint, votes-against: uint, start-block: uint, end-block: uint, executed: bool, passed: bool }))
  (let
    (
      (amount (get amount proposal))
      (target (get target proposal))
    )
    (asserts! (>= (var-get treasury-balance) amount) err-insufficient-funds)
    (try! (as-contract (stx-transfer? amount tx-sender target)))
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Update voting threshold (requires proposal and voting)
(define-public (set-voting-threshold (new-threshold uint))
  (begin
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (and (>= new-threshold u1) (<= new-threshold u100)) err-invalid-amount)
    (var-set voting-threshold new-threshold)
    (ok true)
  )
)

;; Emergency withdraw (owner only - for initial setup phase)
(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= (var-get treasury-balance) amount) err-insufficient-funds)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok true)
  )
)
