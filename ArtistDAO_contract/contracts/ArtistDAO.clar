;; title: ArtistDAO
;; version: 1.0.0
;; summary: Creative community coordination for artist curation
;; description: A DAO contract that enables community-driven curation of artists
;;              through proposals, voting, and membership management.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-proposal-expired (err u105))
(define-constant err-proposal-still-active (err u106))
(define-constant err-insufficient-votes (err u107))
(define-constant err-invalid-amount (err u108))

;; Proposal duration in blocks (approximately 1 week at ~10 min/block)
(define-constant proposal-duration u1008)
(define-constant minimum-votes-required u3)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var member-count uint u0)
(define-data-var treasury-balance uint u0)

;; data maps

;; Track DAO members and their voting power
(define-map members
  principal
  {
    voting-power: uint,
    joined-at: uint,
    proposals-created: uint
  }
)

;; Track artist proposals
(define-map proposals
  uint
  {
    proposer: principal,
    artist-address: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    executed: bool
  }
)

;; Track who voted on which proposal
(define-map votes
  {proposal-id: uint, voter: principal}
  {vote: bool}
)

;; private functions

(define-private (is-member (account principal))
  (is-some (map-get? members account))
)

(define-private (get-voting-power (account principal))
  (default-to u0
    (get voting-power (map-get? members account))
  )
)

(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (let
        (
          (created-at (get created-at proposal))
        )
        (<= stacks-block-height (+ created-at proposal-duration))
      )
    false
  )
)

;; public functions

;; Join the DAO as a member
(define-public (join-dao)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (is-member caller)) err-already-member)
    (map-set members caller {
      voting-power: u1,
      joined-at: stacks-block-height,
      proposals-created: u0
    })
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

;; Create a proposal to curate an artist
(define-public (create-proposal
    (artist-address principal)
    (title (string-ascii 100))
    (description (string-ascii 500))
  )
  (let
    (
      (caller tx-sender)
      (new-proposal-id (+ (var-get proposal-count) u1))
      (member-data (unwrap! (map-get? members caller) err-not-member))
    )
    ;; Create the proposal
    (map-set proposals new-proposal-id {
      proposer: caller,
      artist-address: artist-address,
      title: title,
      description: description,
      votes-for: u0,
      votes-against: u0,
      created-at: stacks-block-height,
      executed: false
    })

    ;; Update member's proposal count
    (map-set members caller
      (merge member-data {proposals-created: (+ (get proposals-created member-data) u1)})
    )

    (var-set proposal-count new-proposal-id)
    (ok new-proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (voter-power (get-voting-power caller))
      (vote-key {proposal-id: proposal-id, voter: caller})
    )
    ;; Verify voter is a member
    (asserts! (is-member caller) err-not-member)

    ;; Verify proposal is still active
    (asserts! (is-proposal-active proposal-id) err-proposal-expired)

    ;; Verify hasn't voted already
    (asserts! (is-none (map-get? votes vote-key)) err-already-voted)

    ;; Record the vote
    (map-set votes vote-key {vote: vote-for})

    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal {
        votes-for: (if vote-for
          (+ (get votes-for proposal) voter-power)
          (get votes-for proposal)
        ),
        votes-against: (if (not vote-for)
          (+ (get votes-against proposal) voter-power)
          (get votes-against proposal)
        )
      })
    )

    (ok true)
  )
)

;; Execute a passed proposal (add artist to DAO with voting power)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (artist (get artist-address proposal))
    )
    ;; Verify proposal is not already executed
    (asserts! (not (get executed proposal)) err-proposal-still-active)

    ;; Verify proposal voting period has ended
    (asserts! (not (is-proposal-active proposal-id)) err-proposal-still-active)

    ;; Verify minimum votes were cast
    (asserts! (>= (+ (get votes-for proposal) (get votes-against proposal))
                  minimum-votes-required)
              err-insufficient-votes)

    ;; Verify proposal passed (more votes for than against)
    (asserts! (> (get votes-for proposal) (get votes-against proposal))
              err-insufficient-votes)

    ;; Mark proposal as executed
    (map-set proposals proposal-id (merge proposal {executed: true}))

    ;; Add artist as member with voting power
    (map-set members artist {
      voting-power: u1,
      joined-at: stacks-block-height,
      proposals-created: u0
    })

    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

;; Contribute to DAO treasury
(define-public (contribute-to-treasury (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Increase voting power (can only be called by contract owner for now)
(define-public (increase-voting-power (member principal) (additional-power uint))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-not-member))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set members member
      (merge member-data {
        voting-power: (+ (get voting-power member-data) additional-power)
      })
    )
    (ok true)
  )
)

;; read only functions

;; Get member information
(define-read-only (get-member (account principal))
  (map-get? members account)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Check if user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

;; Get current member count
(define-read-only (get-member-count)
  (ok (var-get member-count))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

;; Check if proposal is currently active
(define-read-only (check-proposal-active (proposal-id uint))
  (ok (is-proposal-active proposal-id))
)

;; Get vote status for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)
