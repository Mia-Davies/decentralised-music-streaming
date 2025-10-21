;; Music Discovery Smart Contract
;; Manages fair discovery algorithms, community playlists, licensing, and analytics

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-AMOUNT (err u201))
(define-constant ERR-NOT-FOUND (err u202))
(define-constant ERR-ALREADY-EXISTS (err u203))
(define-constant ERR-INSUFFICIENT-FUNDS (err u204))
(define-constant ERR-INVALID-RATING (err u205))
(define-constant ERR-CONTENT-INACTIVE (err u206))
(define-constant MIN-TRACK-PRICE u100000) ;; 0.1 STX minimum price
(define-constant MAX-RATING u5)
(define-constant ROYALTY-PERCENTAGE u1000) ;; 10% royalties (1000 basis points)
(define-constant DISCOVERY-BOOST-THRESHOLD u10) ;; Minimum ratings for discovery boost

;; Data Variables
(define-data-var next-track-id uint u1)
(define-data-var next-playlist-id uint u1)
(define-data-var next-license-id uint u1)
(define-data-var platform-royalty-rate uint u500) ;; 5% platform royalty rate
(define-data-var diversity-multiplier uint u150) ;; 1.5x boost for diverse content

;; Data Maps
(define-map tracks
  { track-id: uint }
  {
    artist-id: uint,
    title: (string-ascii 100),
    genre: (string-ascii 50),
    duration: uint,
    price: uint,
    release-date: uint,
    play-count: uint,
    total-ratings: uint,
    rating-sum: uint,
    average-rating: uint,
    royalty-earned: uint,
    diversity-score: uint,
    active: bool,
    metadata-uri: (string-ascii 200)
  }
)

(define-map track-ratings
  { track-id: uint, rater: principal }
  { rating: uint, review: (optional (string-utf8 500)), rated-at: uint }
)

(define-map playlists
  { playlist-id: uint }
  {
    creator: principal,
    name: (string-ascii 100),
    description: (string-utf8 500),
    track-count: uint,
    followers: uint,
    collaborative: bool,
    public: bool,
    created-at: uint,
    updated-at: uint
  }
)

(define-map playlist-tracks
  { playlist-id: uint, position: uint }
  { track-id: uint, added-by: principal, added-at: uint }
)

(define-map licenses
  { license-id: uint }
  {
    track-id: uint,
    licensee: principal,
    license-type: (string-ascii 50),
    usage-rights: (string-ascii 200),
    price: uint,
    duration: uint,
    start-date: uint,
    end-date: uint,
    royalty-split: uint,
    active: bool
  }
)

(define-map artist-analytics
  { artist-id: uint, period: uint }
  {
    total-plays: uint,
    unique-listeners: uint,
    total-earnings: uint,
    fan-engagement: uint,
    discovery-score: uint,
    trending-tracks: uint
  }
)

(define-map content-promotion
  { track-id: uint }
  {
    promotion-score: uint,
    diversity-bonus: uint,
    community-rating: uint,
    algorithm-weight: uint,
    featured: bool,
    boost-until: uint
  }
)

;; Public Functions

;; Upload a new music track
(define-public (upload-track 
  (artist-id uint)
  (title (string-ascii 100))
  (genre (string-ascii 50))
  (duration uint)
  (price uint)
  (metadata-uri (string-ascii 200))
)
  (let
    (
      (current-id (var-get next-track-id))
      (diversity-score (calculate-diversity-score genre))
    )
    (asserts! (>= price MIN-TRACK-PRICE) ERR-INVALID-AMOUNT)
    (asserts! (> (len title) u0) ERR-INVALID-AMOUNT)
    (asserts! (> duration u0) ERR-INVALID-AMOUNT)
    
    (map-set tracks
      { track-id: current-id }
      {
        artist-id: artist-id,
        title: title,
        genre: genre,
        duration: duration,
        price: price,
        release-date: burn-block-height,
        play-count: u0,
        total-ratings: u0,
        rating-sum: u0,
        average-rating: u0,
        royalty-earned: u0,
        diversity-score: diversity-score,
        active: true,
        metadata-uri: metadata-uri
      }
    )
    
    ;; Initialize promotion data for new track
    (map-set content-promotion
      { track-id: current-id }
      {
        promotion-score: u0,
        diversity-bonus: diversity-score,
        community-rating: u0,
        algorithm-weight: u100, ;; Base weight
        featured: false,
        boost-until: u0
      }
    )
    
    (var-set next-track-id (+ current-id u1))
    (ok current-id)
  )
)

;; Create a new playlist
(define-public (create-playlist 
  (name (string-ascii 100))
  (description (string-utf8 500))
  (collaborative bool)
  (public bool)
)
  (let
    (
      (current-id (var-get next-playlist-id))
      (creator tx-sender)
    )
    (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
    
    (map-set playlists
      { playlist-id: current-id }
      {
        creator: creator,
        name: name,
        description: description,
        track-count: u0,
        followers: u0,
        collaborative: collaborative,
        public: public,
        created-at: burn-block-height,
        updated-at: burn-block-height
      }
    )
    
    (var-set next-playlist-id (+ current-id u1))
    (ok current-id)
  )
)

;; Add track to playlist
(define-public (add-to-playlist (playlist-id uint) (track-id uint))
  (let
    (
      (playlist (unwrap! (map-get? playlists { playlist-id: playlist-id }) ERR-NOT-FOUND))
      (track (unwrap! (map-get? tracks { track-id: track-id }) ERR-NOT-FOUND))
      (new-position (+ (get track-count playlist) u1))
    )
    (asserts! (get active track) ERR-CONTENT-INACTIVE)
    (asserts! (or (is-eq (get creator playlist) tx-sender) (get collaborative playlist)) ERR-NOT-AUTHORIZED)
    
    (map-set playlist-tracks
      { playlist-id: playlist-id, position: new-position }
      { track-id: track-id, added-by: tx-sender, added-at: burn-block-height }
    )
    
    (map-set playlists
      { playlist-id: playlist-id }
      (merge playlist {
        track-count: new-position,
        updated-at: burn-block-height
      })
    )
    
    (ok new-position)
  )
)

;; Rate a track for discovery algorithm
(define-public (rate-content (track-id uint) (rating uint) (review (optional (string-utf8 500))))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) ERR-NOT-FOUND))
      (rater tx-sender)
      (existing-rating (map-get? track-ratings { track-id: track-id, rater: rater }))
    )
    (asserts! (get active track) ERR-CONTENT-INACTIVE)
    (asserts! (<= rating MAX-RATING) ERR-INVALID-RATING)
    (asserts! (> rating u0) ERR-INVALID-RATING)
    
    ;; Update or create rating
    (map-set track-ratings
      { track-id: track-id, rater: rater }
      { rating: rating, review: review, rated-at: burn-block-height }
    )
    
    ;; Update track statistics
    (let
      (
        (new-total-ratings (if (is-none existing-rating) 
                            (+ (get total-ratings track) u1)
                            (get total-ratings track)))
        (rating-adjustment (if (is-some existing-rating)
                           (- rating (get rating (unwrap-panic existing-rating)))
                           rating))
        (new-rating-sum (+ (get rating-sum track) rating-adjustment))
        (new-average (/ new-rating-sum new-total-ratings))
      )
      (map-set tracks
        { track-id: track-id }
        (merge track {
          total-ratings: new-total-ratings,
          rating-sum: new-rating-sum,
          average-rating: new-average
        })
      )
      
      ;; Update promotion scoring based on ratings
      (try! (update-promotion-score track-id new-average new-total-ratings))
    )
    
    (ok true)
  )
)

;; Create a licensing agreement
(define-public (license-track 
  (track-id uint)
  (license-type (string-ascii 50))
  (usage-rights (string-ascii 200))
  (duration uint)
  (royalty-split uint)
)
  (let
    (
      (current-id (var-get next-license-id))
      (track (unwrap! (map-get? tracks { track-id: track-id }) ERR-NOT-FOUND))
      (licensee tx-sender)
    )
    (asserts! (get active track) ERR-CONTENT-INACTIVE)
    (asserts! (<= royalty-split u10000) ERR-INVALID-AMOUNT) ;; Max 100%
    (asserts! (> duration u0) ERR-INVALID-AMOUNT)
    
    ;; Pay licensing fee (track price)
    (try! (stx-transfer? (get price track) licensee tx-sender))
    
    (map-set licenses
      { license-id: current-id }
      {
        track-id: track-id,
        licensee: licensee,
        license-type: license-type,
        usage-rights: usage-rights,
        price: (get price track),
        duration: duration,
        start-date: burn-block-height,
        end-date: (+ burn-block-height duration),
        royalty-split: royalty-split,
        active: true
      }
    )
    
    (var-set next-license-id (+ current-id u1))
    (ok current-id)
  )
)

;; Distribute royalties to track owner
(define-public (distribute-royalties (track-id uint) (amount uint))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) ERR-NOT-FOUND))
      (platform-fee (/ (* amount (var-get platform-royalty-rate)) u10000))
      (artist-amount (- amount platform-fee))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Update track royalty earnings
    (map-set tracks
      { track-id: track-id }
      (merge track {
        royalty-earned: (+ (get royalty-earned track) artist-amount)
      })
    )
    
    (ok artist-amount)
  )
)

;; Promote diverse content in discovery algorithm
(define-public (promote-diverse-content (track-id uint))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) ERR-NOT-FOUND))
      (promotion (unwrap! (map-get? content-promotion { track-id: track-id }) ERR-NOT-FOUND))
    )
    (asserts! (get active track) ERR-CONTENT-INACTIVE)
    (asserts! (>= (get total-ratings track) DISCOVERY-BOOST-THRESHOLD) ERR-INVALID-AMOUNT)
    
    (let
      (
        (diversity-bonus (if (>= (get diversity-score track) u75)
                          (var-get diversity-multiplier)
                          u100))
        (new-algorithm-weight (* (get algorithm-weight promotion) diversity-bonus))
      )
      (map-set content-promotion
        { track-id: track-id }
        (merge promotion {
          algorithm-weight: (/ new-algorithm-weight u100),
          boost-until: (+ burn-block-height u1008) ;; ~1 week boost
        })
      )
    )
    
    (ok true)
  )
)

;; Read Only Functions

(define-read-only (get-track (track-id uint))
  (map-get? tracks { track-id: track-id })
)

(define-read-only (get-playlist (playlist-id uint))
  (map-get? playlists { playlist-id: playlist-id })
)

(define-read-only (get-track-rating (track-id uint) (rater principal))
  (map-get? track-ratings { track-id: track-id, rater: rater })
)

(define-read-only (get-license (license-id uint))
  (map-get? licenses { license-id: license-id })
)

(define-read-only (get-playlist-track (playlist-id uint) (position uint))
  (map-get? playlist-tracks { playlist-id: playlist-id, position: position })
)

(define-read-only (get-promotion-data (track-id uint))
  (map-get? content-promotion { track-id: track-id })
)

(define-read-only (get-analytics (artist-id uint) (period uint))
  (map-get? artist-analytics { artist-id: artist-id, period: period })
)

;; Get discovery score for fair algorithm
(define-read-only (get-discovery-score (track-id uint))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) (err u0)))
      (promotion (unwrap! (map-get? content-promotion { track-id: track-id }) (err u0)))
    )
    (ok {
      base-score: (get average-rating track),
      diversity-bonus: (get diversity-score track),
      algorithm-weight: (get algorithm-weight promotion),
      final-score: (* (+ (get average-rating track) (get diversity-score track)) 
                     (get algorithm-weight promotion))
    })
  )
)

;; Private Functions

(define-private (calculate-diversity-score (genre (string-ascii 50)))
  ;; Simple diversity calculation based on genre popularity
  ;; In a real implementation, this would use more sophisticated metrics
  (if (or (is-eq genre "indie") (is-eq genre "experimental") (is-eq genre "world"))
    u90  ;; High diversity score for underrepresented genres
    (if (or (is-eq genre "jazz") (is-eq genre "classical") (is-eq genre "folk"))
      u75  ;; Medium diversity score
      u50  ;; Standard score for mainstream genres
    )
  )
)

(define-private (update-promotion-score (track-id uint) (average-rating uint) (total-ratings uint))
  (let
    (
      (promotion (unwrap! (map-get? content-promotion { track-id: track-id }) ERR-NOT-FOUND))
      (community-score (* average-rating total-ratings))
      (new-promotion-score (+ (get promotion-score promotion) community-score))
    )
    (map-set content-promotion
      { track-id: track-id }
      (merge promotion {
        promotion-score: new-promotion-score,
        community-rating: average-rating
      })
    )
    (ok true)
  )
)

