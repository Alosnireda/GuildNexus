;; GuildNexus Protocol - Membership Management Smart Contract
;; Contract: member-registry
;; Purpose: Manage decentralized organization memberships with tiered access,
;; voting rights, and automated fee collection

;; Contract owner and admin controls
(define-constant CONTRACT-ADMIN tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u103))
(define-constant ERR-INVALID-TIER (err u104))
(define-constant ERR-MEMBERSHIP-EXPIRED (err u105))
(define-constant ERR-INVALID-PROPOSAL (err u106))

;; Membership tiers and pricing (in microSTX)
(define-constant TIER-BASIC u1)
(define-constant TIER-PREMIUM u2)
(define-constant TIER-VIP u3)
(define-constant BASIC-FEE u5000000)    ;; 5 STX
(define-constant PREMIUM-FEE u15000000) ;; 15 STX
(define-constant VIP-FEE u30000000)     ;; 30 STX
(define-constant MEMBERSHIP-DURATION u52560) ;; ~1 year in blocks

;; Member information storage
(define-map members
  { member: principal }
  {
    tier: uint,
    join-date: uint,
    expiry-date: uint,
    voting-power: uint,
    total-paid: uint,
    is-active: bool
  }
)

;; Governance proposals
(define-map proposals
  { proposal-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    end-block: uint,
    executed: bool,
    min-tier-required: uint
  }
)

;; Track voting on proposals
(define-map votes
  { voter: principal, proposal-id: uint }
  { vote: bool, voting-power: uint }
)

;; Contract state variables
(define-data-var next-proposal-id uint u1)
(define-data-var total-members uint u0)
(define-data-var treasury-balance uint u0)

;; Helper function to get membership tier pricing
(define-private (get-tier-fee (tier uint))
  (if (is-eq tier TIER-BASIC) BASIC-FEE
    (if (is-eq tier TIER-PREMIUM) PREMIUM-FEE
      (if (is-eq tier TIER-VIP) VIP-FEE
        u0))))

;; Helper function to get voting power based on tier
(define-private (get-voting-power (tier uint))
  (if (is-eq tier TIER-BASIC) u1
    (if (is-eq tier TIER-PREMIUM) u3
      (if (is-eq tier TIER-VIP) u5
        u0))))

;; Check if membership is currently active
(define-private (is-membership-active (member principal))
  (match (map-get? members { member: member })
    member-data (and (get is-active member-data) 
                     (> (get expiry-date member-data) block-height))
    false))

;; Join as a new member with specified tier
(define-public (join-membership (tier uint))
  (let ((fee (get-tier-fee tier))
        (existing-member (map-get? members { member: tx-sender })))
    (asserts! (> tier u0) ERR-INVALID-TIER)
    (asserts! (<= tier TIER-VIP) ERR-INVALID-TIER)
    (asserts! (> fee u0) ERR-INVALID-TIER)
    (asserts! (is-none existing-member) ERR-ALREADY-MEMBER)
    (asserts! (>= (stx-get-balance tx-sender) fee) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Transfer membership fee to contract
    (try! (stx-transfer? fee tx-sender (as-contract tx-sender)))
    
    ;; Create membership record
    (map-set members
      { member: tx-sender }
      {
        tier: tier,
        join-date: block-height,
        expiry-date: (+ block-height MEMBERSHIP-DURATION),
        voting-power: (get-voting-power tier),
        total-paid: fee,
        is-active: true
      })
    
    ;; Update contract state
    (var-set total-members (+ (var-get total-members) u1))
    (var-set treasury-balance (+ (var-get treasury-balance) fee))
    
    (ok true)))

;; Renew existing membership
(define-public (renew-membership)
  (let ((member-data (unwrap! (map-get? members { member: tx-sender }) ERR-NOT-MEMBER))
        (fee (get-tier-fee (get tier member-data))))
    (asserts! (>= (stx-get-balance tx-sender) fee) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Transfer renewal fee
    (try! (stx-transfer? fee tx-sender (as-contract tx-sender)))
    
    ;; Extend membership
    (map-set members
      { member: tx-sender }
      (merge member-data {
        expiry-date: (+ block-height MEMBERSHIP-DURATION),
        total-paid: (+ (get total-paid member-data) fee),
        is-active: true
      }))
    
    (var-set treasury-balance (+ (var-get treasury-balance) fee))
    (ok true)))

;; Upgrade membership tier
(define-public (upgrade-tier (new-tier uint))
  (let ((member-data (unwrap! (map-get? members { member: tx-sender }) ERR-NOT-MEMBER))
        (current-tier (get tier member-data))
        (upgrade-fee (- (get-tier-fee new-tier) (get-tier-fee current-tier))))
    (asserts! (is-membership-active tx-sender) ERR-MEMBERSHIP-EXPIRED)
    (asserts! (> new-tier current-tier) ERR-INVALID-TIER)
    (asserts! (<= new-tier TIER-VIP) ERR-INVALID-TIER)
    (asserts! (>= (stx-get-balance tx-sender) upgrade-fee) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Transfer upgrade fee
    (try! (stx-transfer? upgrade-fee tx-sender (as-contract tx-sender)))
    
    ;; Update membership
    (map-set members
      { member: tx-sender }
      (merge member-data {
        tier: new-tier,
        voting-power: (get-voting-power new-tier),
        total-paid: (+ (get total-paid member-data) upgrade-fee)
      }))
    
    (var-set treasury-balance (+ (var-get treasury-balance) upgrade-fee))
    (ok true)))

;; Create governance proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (min-tier uint))
  (let ((proposal-id (var-get next-proposal-id)))
    (asserts! (is-membership-active tx-sender) ERR-MEMBERSHIP-EXPIRED)
    (asserts! (<= min-tier TIER-VIP) ERR-INVALID-TIER)
    
    (map-set proposals
      { proposal-id: proposal-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        end-block: (+ block-height u1440), ;; ~1 day voting period
        executed: false,
        min-tier-required: min-tier
      })
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)))

;; Vote on governance proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let ((member-data (unwrap! (map-get? members { member: tx-sender }) ERR-NOT-MEMBER))
        (proposal-data (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-INVALID-PROPOSAL))
        (existing-vote (map-get? votes { voter: tx-sender, proposal-id: proposal-id })))
    
    (asserts! (is-membership-active tx-sender) ERR-MEMBERSHIP-EXPIRED)
    (asserts! (>= (get tier member-data) (get min-tier-required proposal-data)) ERR-NOT-AUTHORIZED)
    (asserts! (<= block-height (get end-block proposal-data)) ERR-INVALID-PROPOSAL)
    (asserts! (is-none existing-vote) ERR-ALREADY-MEMBER)
    
    (let ((voting-power (get voting-power member-data)))
      ;; Record vote
      (map-set votes
        { voter: tx-sender, proposal-id: proposal-id }
        { vote: vote-for, voting-power: voting-power })
      
      ;; Update proposal vote counts
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal-data {
          votes-for: (if vote-for (+ (get votes-for proposal-data) voting-power) (get votes-for proposal-data)),
          votes-against: (if vote-for (get votes-against proposal-data) (+ (get votes-against proposal-data) voting-power))
        })))
    
    (ok true)))

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? members { member: member }))

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id }))

;; Check if member has active membership
(define-read-only (is-active-member (member principal))
  (is-membership-active member))

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-members: (var-get total-members),
    treasury-balance: (var-get treasury-balance),
    next-proposal-id: (var-get next-proposal-id)
  })

;; Admin function to deactivate member (emergency only)
(define-public (deactivate-member (member principal))
  (let ((member-data (unwrap! (map-get? members { member: member }) ERR-NOT-MEMBER)))
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    
    (map-set members
      { member: member }
      (merge member-data { is-active: false }))
    
    (ok true)))