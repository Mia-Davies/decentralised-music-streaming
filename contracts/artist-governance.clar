;; Artist Governance Smart Contract
;; Manages artist-controlled governance, fan funding, concert coordination, and collaboration tools

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-VOTING-ENDED (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant MIN-PROPOSAL-AMOUNT u1000000) ;; 1 STX minimum for proposals
(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks

;; Data Variables
(define-data-var next-artist-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var next-collaboration-id uint u1)
(define-data-var platform-fee-rate uint u250) ;; 2.5% platform fee (250 basis points)

;; Data Maps
(define-map artists
  { artist-id: uint }
  {
    wallet: principal,
    name: (string-ascii 50),
    bio: (string-utf8 500),
    verified: bool,
    total-funding: uint,
    fan-count: uint,
    reputation-score: uint,
    join-date: uint
  }
)

(define-map artist-wallet-lookup
  { wallet: principal }
  { artist-id: uint }
)

(define-map governance-proposals
  { proposal-id: uint }
  {
    proposer: uint,
    title: (string-ascii 100),
    description: (string-utf8 1000),
    proposal-type: (string-ascii 20),
    amount-requested: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    passed: bool
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: uint }
  { vote: bool, weight: uint }
)

(define-map artist-funding
  { artist-id: uint, funder: principal }
  { total-amount: uint, tip-count: uint, last-funding: uint }
)

(define-map events
  { event-id: uint }
  {
    organizer: uint,
    title: (string-ascii 100),
    description: (string-utf8 500),
    venue: (string-ascii 100),
    date: uint,
    ticket-price: uint,
    max-capacity: uint,
    tickets-sold: uint,
    revenue: uint,
    active: bool
  }
)

(define-map collaborations
  { collaboration-id: uint }
  {
    initiator: uint,
    collaborator: uint,
    project-name: (string-ascii 100),
    description: (string-utf8 500),
    status: (string-ascii 20),
    revenue-split: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; Public Functions

;; Register as an artist on the platform
(define-public (register-artist (name (string-ascii 50)) (bio (string-utf8 500)))
  (let
    (
      (current-id (var-get next-artist-id))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? artist-wallet-lookup { wallet: caller })) ERR-ALREADY-EXISTS)
    (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
    
    (map-set artists
      { artist-id: current-id }
      {
        wallet: caller,
        name: name,
        bio: bio,
        verified: false,
        total-funding: u0,
        fan-count: u0,
        reputation-score: u100,
        join-date: burn-block-height
      }
    )
    
    (map-set artist-wallet-lookup
      { wallet: caller }
      { artist-id: current-id }
    )
    
    (var-set next-artist-id (+ current-id u1))
    (ok current-id)
  )
)

;; Submit a governance proposal
(define-public (submit-proposal 
  (title (string-ascii 100)) 
  (description (string-utf8 1000)) 
  (proposal-type (string-ascii 20))
  (amount-requested uint)
)
  (let
    (
      (current-id (var-get next-proposal-id))
      (artist-lookup (unwrap! (map-get? artist-wallet-lookup { wallet: tx-sender }) ERR-NOT-FOUND))
      (artist-id (get artist-id artist-lookup))
    )
    (asserts! (>= amount-requested MIN-PROPOSAL-AMOUNT) ERR-INVALID-AMOUNT)
    (asserts! (> (len title) u0) ERR-INVALID-AMOUNT)
    
    (map-set governance-proposals
      { proposal-id: current-id }
      {
        proposer: artist-id,
        title: title,
        description: description,
        proposal-type: proposal-type,
        amount-requested: amount-requested,
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        start-block: burn-block-height,
        end-block: (+ burn-block-height VOTING-PERIOD),
        executed: false,
        passed: false
      }
    )
    
    (var-set next-proposal-id (+ current-id u1))
    (ok current-id)
  )
)

;; Vote on a governance proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let
    (
      (artist-lookup (unwrap! (map-get? artist-wallet-lookup { wallet: tx-sender }) ERR-NOT-FOUND))
      (artist-id (get artist-id artist-lookup))
      (proposal (unwrap! (map-get? governance-proposals { proposal-id: proposal-id }) ERR-NOT-FOUND))
      (voting-weight (calculate-voting-weight artist-id))
    )
    (asserts! (<= burn-block-height (get end-block proposal)) ERR-VOTING-ENDED)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: artist-id })) ERR-ALREADY-VOTED)
    
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: artist-id }
      { vote: vote, weight: voting-weight }
    )
    
    (map-set governance-proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote (+ (get votes-for proposal) voting-weight) (get votes-for proposal)),
        votes-against: (if (not vote) (+ (get votes-against proposal) voting-weight) (get votes-against proposal)),
        total-voters: (+ (get total-voters proposal) u1)
      })
    )
    
    (ok true)
  )
)

;; Fund an artist directly
(define-public (fund-artist (artist-id uint) (amount uint))
  (let
    (
      (artist (unwrap! (map-get? artists { artist-id: artist-id }) ERR-NOT-FOUND))
      (funder tx-sender)
      (platform-fee (/ (* amount (var-get platform-fee-rate)) u10000))
      (artist-amount (- amount platform-fee))
      (existing-funding (default-to { total-amount: u0, tip-count: u0, last-funding: u0 }
                          (map-get? artist-funding { artist-id: artist-id, funder: funder })))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer funds to artist
    (try! (stx-transfer? artist-amount funder (get wallet artist)))
    
    ;; Update artist funding record
    (map-set artist-funding
      { artist-id: artist-id, funder: funder }
      {
        total-amount: (+ (get total-amount existing-funding) amount),
        tip-count: (+ (get tip-count existing-funding) u1),
        last-funding: burn-block-height
      }
    )
    
    ;; Update artist total funding and fan count
    (map-set artists
      { artist-id: artist-id }
      (merge artist {
        total-funding: (+ (get total-funding artist) artist-amount),
        fan-count: (+ (get fan-count artist) u1)
      })
    )
    
    (ok artist-amount)
  )
)

;; Send a tip to an artist
(define-public (tip-artist (artist-id uint) (amount uint) (message (optional (string-utf8 200))))
  (fund-artist artist-id amount)
)

;; Create an event/concert listing
(define-public (create-event 
  (title (string-ascii 100))
  (description (string-utf8 500))
  (venue (string-ascii 100))
  (date uint)
  (ticket-price uint)
  (max-capacity uint)
)
  (let
    (
      (current-id (var-get next-event-id))
      (artist-lookup (unwrap! (map-get? artist-wallet-lookup { wallet: tx-sender }) ERR-NOT-FOUND))
      (artist-id (get artist-id artist-lookup))
    )
    (asserts! (> (len title) u0) ERR-INVALID-AMOUNT)
    (asserts! (> date burn-block-height) ERR-INVALID-AMOUNT)
    
    (map-set events
      { event-id: current-id }
      {
        organizer: artist-id,
        title: title,
        description: description,
        venue: venue,
        date: date,
        ticket-price: ticket-price,
        max-capacity: max-capacity,
        tickets-sold: u0,
        revenue: u0,
        active: true
      }
    )
    
    (var-set next-event-id (+ current-id u1))
    (ok current-id)
  )
)

;; Request collaboration with another artist
(define-public (collaborate-request 
  (collaborator-id uint)
  (project-name (string-ascii 100))
  (description (string-utf8 500))
  (revenue-split uint)
)
  (let
    (
      (current-id (var-get next-collaboration-id))
      (artist-lookup (unwrap! (map-get? artist-wallet-lookup { wallet: tx-sender }) ERR-NOT-FOUND))
      (initiator-id (get artist-id artist-lookup))
    )
    (asserts! (not (is-eq initiator-id collaborator-id)) ERR-INVALID-AMOUNT)
    (asserts! (is-some (map-get? artists { artist-id: collaborator-id })) ERR-NOT-FOUND)
    (asserts! (<= revenue-split u100) ERR-INVALID-AMOUNT)
    
    (map-set collaborations
      { collaboration-id: current-id }
      {
        initiator: initiator-id,
        collaborator: collaborator-id,
        project-name: project-name,
        description: description,
        status: "pending",
        revenue-split: revenue-split,
        created-at: burn-block-height,
        completed-at: none
      }
    )
    
    (var-set next-collaboration-id (+ current-id u1))
    (ok current-id)
  )
)

;; Read Only Functions

(define-read-only (get-artist (artist-id uint))
  (map-get? artists { artist-id: artist-id })
)

(define-read-only (get-artist-by-wallet (wallet principal))
  (match (map-get? artist-wallet-lookup { wallet: wallet })
    lookup (map-get? artists { artist-id: (get artist-id lookup) })
    none
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? governance-proposals { proposal-id: proposal-id })
)

(define-read-only (get-event (event-id uint))
  (map-get? events { event-id: event-id })
)

(define-read-only (get-collaboration (collaboration-id uint))
  (map-get? collaborations { collaboration-id: collaboration-id })
)

(define-read-only (get-funding-info (artist-id uint) (funder principal))
  (map-get? artist-funding { artist-id: artist-id, funder: funder })
)

;; Private Functions

(define-private (calculate-voting-weight (artist-id uint))
  (let
    (
      (artist (unwrap-panic (map-get? artists { artist-id: artist-id })))
      (base-weight u1)
      (reputation-bonus (/ (get reputation-score artist) u100))
      (funding-bonus (/ (get total-funding artist) u1000000))
    )
    (+ base-weight reputation-bonus funding-bonus)
  )
)

