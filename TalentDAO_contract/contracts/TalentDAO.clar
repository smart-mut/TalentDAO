;; title: TalentDAO
;; version: 1.0.0
;; summary: Artist community governance platform for creative talent selection
;; description: Manages reputation-weighted voting for performance opportunity allocation

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-reputation (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-proposal-closed (err u105))
(define-constant err-proposal-not-closed (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-invalid-input (err u108))

;; Minimum reputation required to create proposals
(define-constant min-reputation-to-propose u100)

;; data vars
;;
(define-data-var proposal-nonce uint u0)

;; data maps
;;

;; Artist profiles with reputation scores
(define-map artists
    principal
    {
        reputation: uint,
        total-votes-cast: uint,
        total-proposals-created: uint,
        member-since: uint
    }
)

;; Performance opportunity proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        artist-candidate: principal,
        created-at: uint,
        voting-end-height: uint,
        total-votes-for: uint,
        total-votes-against: uint,
        total-weighted-votes-for: uint,
        total-weighted-votes-against: uint,
        executed: bool,
        passed: bool
    }
)

;; Track individual votes on proposals
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote-for: bool,
        vote-weight: uint,
        voted-at: uint
    }
)

;; Track artist performance history
(define-map artist-performances
    { artist: principal, performance-id: uint }
    {
        opportunity-title: (string-ascii 100),
        completion-status: (string-ascii 20),
        rating: uint,
        rated-at: uint
    }
)

(define-map artist-performance-count
    principal
    uint
)

;; public functions
;;

;; Register as an artist in the DAO
(define-public (register-artist)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? artists caller)) err-already-exists)
        (ok (map-set artists caller {
            reputation: u50,  ;; Starting reputation
            total-votes-cast: u0,
            total-proposals-created: u0,
            member-since: stacks-block-height
        }))
    )
)

;; Create a proposal for performance opportunity allocation
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (artist-candidate principal)
    (voting-duration uint))
    (let
        (
            (caller tx-sender)
            (caller-data (unwrap! (map-get? artists caller) err-not-found))
            (proposal-id (var-get proposal-nonce))
        )
        ;; Check if caller has minimum reputation
        (asserts! (>= (get reputation caller-data) min-reputation-to-propose) err-insufficient-reputation)
        ;; Verify artist candidate is registered
        (asserts! (is-some (map-get? artists artist-candidate)) err-not-found)
        ;; Verify valid duration
        (asserts! (> voting-duration u0) err-invalid-input)

        ;; Create the proposal
        (map-set proposals proposal-id {
            proposer: caller,
            title: title,
            description: description,
            artist-candidate: artist-candidate,
            created-at: stacks-block-height,
            voting-end-height: (+ stacks-block-height voting-duration),
            total-votes-for: u0,
            total-votes-against: u0,
            total-weighted-votes-for: u0,
            total-weighted-votes-against: u0,
            executed: false,
            passed: false
        })

        ;; Update caller stats
        (map-set artists caller (merge caller-data {
            total-proposals-created: (+ (get total-proposals-created caller-data) u1)
        }))

        ;; Increment proposal nonce
        (var-set proposal-nonce (+ proposal-id u1))

        (ok proposal-id)
    )
)

;; Cast a reputation-weighted vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-data (unwrap! (map-get? artists caller) err-not-found))
            (vote-weight (get reputation voter-data))
        )
        ;; Check if voting is still open
        (asserts! (< stacks-block-height (get voting-end-height proposal)) err-proposal-closed)
        ;; Check if already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) err-already-voted)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: caller }
            {
                vote-for: vote-for,
                vote-weight: vote-weight,
                voted-at: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id (merge proposal {
                total-votes-for: (+ (get total-votes-for proposal) u1),
                total-weighted-votes-for: (+ (get total-weighted-votes-for proposal) vote-weight)
            }))
            (map-set proposals proposal-id (merge proposal {
                total-votes-against: (+ (get total-votes-against proposal) u1),
                total-weighted-votes-against: (+ (get total-weighted-votes-against proposal) vote-weight)
            }))
        )

        ;; Update voter stats
        (map-set artists caller (merge voter-data {
            total-votes-cast: (+ (get total-votes-cast voter-data) u1)
        }))

        (ok true)
    )
)

;; Execute a proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (artist-candidate (get artist-candidate proposal))
            (artist-data (unwrap! (map-get? artists artist-candidate) err-not-found))
        )
        ;; Check if voting period has ended
        (asserts! (>= stacks-block-height (get voting-end-height proposal)) err-proposal-not-closed)
        ;; Check if not already executed
        (asserts! (not (get executed proposal)) err-already-exists)

        (let
            (
                (passed (> (get total-weighted-votes-for proposal) (get total-weighted-votes-against proposal)))
            )
            ;; Mark as executed
            (map-set proposals proposal-id (merge proposal {
                executed: true,
                passed: passed
            }))

            ;; If passed, increase artist reputation
            (if passed
                (map-set artists artist-candidate (merge artist-data {
                    reputation: (+ (get reputation artist-data) u25)
                }))
                true
            )

            (ok passed)
        )
    )
)

;; Record a performance outcome for an artist
(define-public (record-performance
    (artist principal)
    (opportunity-title (string-ascii 100))
    (completion-status (string-ascii 20))
    (rating uint))
    (let
        (
            (caller tx-sender)
            (artist-data (unwrap! (map-get? artists artist) err-not-found))
            (performance-count (default-to u0 (map-get? artist-performance-count artist)))
        )
        ;; Only contract owner or artist can record (in real DAO, this would be governance-controlled)
        (asserts! (or (is-eq caller contract-owner) (is-eq caller artist)) err-unauthorized)
        ;; Rating should be 1-10
        (asserts! (and (>= rating u1) (<= rating u10)) err-invalid-input)

        ;; Record the performance
        (map-set artist-performances
            { artist: artist, performance-id: performance-count }
            {
                opportunity-title: opportunity-title,
                completion-status: completion-status,
                rating: rating,
                rated-at: stacks-block-height
            }
        )

        ;; Update performance count
        (map-set artist-performance-count artist (+ performance-count u1))

        ;; Adjust reputation based on rating
        (let
            (
                (reputation-change (if (>= rating u7) u10 u0))
                (reputation-penalty (if (< rating u5) u5 u0))
            )
            (map-set artists artist (merge artist-data {
                reputation: (+ (- (get reputation artist-data) reputation-penalty) reputation-change)
            }))
        )

        (ok performance-count)
    )
)

;; Award reputation to an artist (admin function for community contributions)
(define-public (award-reputation (artist principal) (amount uint))
    (let
        (
            (artist-data (unwrap! (map-get? artists artist) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set artists artist (merge artist-data {
            reputation: (+ (get reputation artist-data) amount)
        })))
    )
)

;; read only functions
;;

;; Get artist profile
(define-read-only (get-artist (artist principal))
    (ok (map-get? artists artist))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get artist performance record
(define-read-only (get-performance (artist principal) (performance-id uint))
    (ok (map-get? artist-performances { artist: artist, performance-id: performance-id }))
)

;; Get total number of performances for an artist
(define-read-only (get-artist-performance-count (artist principal))
    (ok (default-to u0 (map-get? artist-performance-count artist)))
)

;; Check if proposal voting is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (and
            (< stacks-block-height (get voting-end-height proposal))
            (not (get executed proposal))
        ))
        (ok false)
    )
)

;; Get current proposal nonce (total proposals created)
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Check if address has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

;; private functions
;;
