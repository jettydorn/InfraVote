;; title: InfraVote
;; version: 1.0.0
;; summary: On-chain voting system for municipal budget allocation
;; description: Implements ranked-choice voting for infrastructure projects with escrow-based fund releases

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-proposal (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-invalid-rank (err u108))
(define-constant err-insufficient-funds (err u109))
(define-constant err-project-not-approved (err u110))
(define-constant err-funds-already-released (err u111))
(define-constant err-project-not-completed (err u112))
(define-constant err-invalid-amount (err u113))

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var voting-round-nonce uint u0)
(define-data-var total-budget uint u0)

;; data maps

;; Project proposals
(define-map proposals
    { proposal-id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposer: principal,
        requested-amount: uint,
        created-at: uint,
        status: (string-ascii 20) ;; "pending", "approved", "rejected", "completed"
    }
)

;; Voting rounds
(define-map voting-rounds
    { round-id: uint }
    {
        title: (string-ascii 100),
        start-block: uint,
        end-block: uint,
        total-budget: uint,
        is-active: bool,
        is-finalized: bool
    }
)

;; Proposals in each voting round
(define-map round-proposals
    { round-id: uint, proposal-id: uint }
    { included: bool }
)

;; Ranked votes: stores voter's ranked preferences (rank 1 = first choice, rank 2 = second, etc.)
(define-map ranked-votes
    { round-id: uint, voter: principal, proposal-id: uint }
    { rank: uint }
)

;; Track if voter has voted in a round
(define-map has-voted
    { round-id: uint, voter: principal }
    { voted: bool }
)

;; Vote tallies for each proposal in a round
(define-map vote-tallies
    { round-id: uint, proposal-id: uint }
    {
        first-choice-votes: uint,
        total-points: uint,
        eliminated: bool
    }
)

;; Escrow for approved projects
(define-map project-escrow
    { proposal-id: uint }
    {
        amount: uint,
        released: bool,
        release-block: uint
    }
)

;; Authorized voters
(define-map authorized-voters
    { voter: principal }
    { authorized: bool, voting-power: uint }
)

;; read-only functions

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-voting-round (round-id uint))
    (map-get? voting-rounds { round-id: round-id })
)

(define-read-only (is-proposal-in-round (round-id uint) (proposal-id uint))
    (default-to false
        (get included (map-get? round-proposals { round-id: round-id, proposal-id: proposal-id }))
    )
)

(define-read-only (get-voter-rank (round-id uint) (voter principal) (proposal-id uint))
    (map-get? ranked-votes { round-id: round-id, voter: voter, proposal-id: proposal-id })
)

(define-read-only (has-voter-voted (round-id uint) (voter principal))
    (default-to false
        (get voted (map-get? has-voted { round-id: round-id, voter: voter }))
    )
)

(define-read-only (get-vote-tally (round-id uint) (proposal-id uint))
    (map-get? vote-tallies { round-id: round-id, proposal-id: proposal-id })
)

(define-read-only (get-project-escrow (proposal-id uint))
    (map-get? project-escrow { proposal-id: proposal-id })
)

(define-read-only (is-authorized-voter (voter principal))
    (default-to false
        (get authorized (map-get? authorized-voters { voter: voter }))
    )
)

(define-read-only (get-voting-power (voter principal))
    (default-to u1
        (get voting-power (map-get? authorized-voters { voter: voter }))
    )
)

(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

(define-read-only (get-voting-round-nonce)
    (ok (var-get voting-round-nonce))
)

(define-read-only (get-total-budget)
    (ok (var-get total-budget))
)

;; public functions

;; Authorize a voter
(define-public (authorize-voter (voter principal) (voting-power uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-voters
            { voter: voter }
            { authorized: true, voting-power: voting-power }
        ))
    )
)

;; Revoke voter authorization
(define-public (revoke-voter (voter principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-voters
            { voter: voter }
            { authorized: false, voting-power: u0 }
        ))
    )
)

;; Create a new infrastructure proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (requested-amount uint))
    (let
        (
            (new-proposal-id (var-get proposal-nonce))
        )
        (asserts! (> requested-amount u0) err-invalid-amount)
        (map-set proposals
            { proposal-id: new-proposal-id }
            {
                title: title,
                description: description,
                proposer: tx-sender,
                requested-amount: requested-amount,
                created-at: stacks-block-height,
                status: "pending"
            }
        )
        (var-set proposal-nonce (+ new-proposal-id u1))
        (ok new-proposal-id)
    )
)

;; Create a new voting round
(define-public (create-voting-round
    (title (string-ascii 100))
    (start-block uint)
    (end-block uint)
    (budget uint))
    (let
        (
            (new-round-id (var-get voting-round-nonce))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> end-block start-block) err-invalid-proposal)
        (asserts! (> budget u0) err-invalid-amount)
        (map-set voting-rounds
            { round-id: new-round-id }
            {
                title: title,
                start-block: start-block,
                end-block: end-block,
                total-budget: budget,
                is-active: true,
                is-finalized: false
            }
        )
        (var-set voting-round-nonce (+ new-round-id u1))
        (var-set total-budget budget)
        (ok new-round-id)
    )
)

;; Add a proposal to a voting round
(define-public (add-proposal-to-round (round-id uint) (proposal-id uint))
    (let
        (
            (round (unwrap! (get-voting-round round-id) err-not-found))
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (get is-active round) err-voting-closed)
        (asserts! (>= stacks-block-height (get start-block round)) err-voting-closed)
        (map-set round-proposals
            { round-id: round-id, proposal-id: proposal-id }
            { included: true }
        )
        ;; Initialize vote tally
        (map-set vote-tallies
            { round-id: round-id, proposal-id: proposal-id }
            { first-choice-votes: u0, total-points: u0, eliminated: false }
        )
        (ok true)
    )
)

;; Submit ranked-choice votes
(define-public (submit-ranked-votes
    (round-id uint)
    (rankings (list 10 { proposal-id: uint, rank: uint })))
    (let
        (
            (round (unwrap! (get-voting-round round-id) err-not-found))
            (voter-power (get-voting-power tx-sender))
        )
        (asserts! (is-authorized-voter tx-sender) err-unauthorized)
        (asserts! (not (has-voter-voted round-id tx-sender)) err-already-voted)
        (asserts! (get is-active round) err-voting-closed)
        (asserts! (>= stacks-block-height (get start-block round)) err-voting-closed)
        (asserts! (<= stacks-block-height (get end-block round)) err-voting-closed)

        ;; Process each ranking
        (fold process-ranking rankings { round-id: round-id, voter: tx-sender, power: voter-power })

        ;; Mark voter as having voted
        (map-set has-voted
            { round-id: round-id, voter: tx-sender }
            { voted: true }
        )
        (ok true)
    )
)

;; Close voting round
(define-public (close-voting-round (round-id uint))
    (let
        (
            (round (unwrap! (get-voting-round round-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (get is-active round) err-voting-closed)
        (asserts! (>= stacks-block-height (get end-block round)) err-voting-active)

        (map-set voting-rounds
            { round-id: round-id }
            (merge round { is-active: false })
        )
        (ok true)
    )
)

;; Finalize voting results and approve winning proposals
(define-public (finalize-round (round-id uint) (winning-proposals (list 5 uint)))
    (let
        (
            (round (unwrap! (get-voting-round round-id) err-not-found))
            (budget (get total-budget round))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get is-active round)) err-voting-active)
        (asserts! (not (get is-finalized round)) err-already-exists)

        ;; Approve winning proposals and set up escrow
        (fold approve-winning-proposal winning-proposals budget)

        ;; Mark round as finalized
        (map-set voting-rounds
            { round-id: round-id }
            (merge round { is-finalized: true })
        )
        (ok true)
    )
)

;; Fund the contract for escrow
(define-public (fund-escrow (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (stx-transfer? amount tx-sender (as-contract tx-sender))
    )
)

;; Release funds from escrow to approved project
(define-public (release-project-funds (proposal-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
            (escrow (unwrap! (get-project-escrow proposal-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status proposal) "approved") err-project-not-approved)
        (asserts! (not (get released escrow)) err-funds-already-released)

        ;; Transfer funds from contract to proposer
        (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get proposer proposal))))

        ;; Mark escrow as released
        (map-set project-escrow
            { proposal-id: proposal-id }
            (merge escrow { released: true, release-block: stacks-block-height })
        )

        ;; Update proposal status
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: "completed" })
        )
        (ok true)
    )
)

;; Mark proposal as completed (for tracking purposes)
(define-public (mark-proposal-completed (proposal-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: "completed" })
        )
        (ok true)
    )
)

;; private functions

;; Process individual ranking
(define-private (process-ranking
    (ranking { proposal-id: uint, rank: uint })
    (context { round-id: uint, voter: principal, power: uint }))
    (let
        (
            (round-id (get round-id context))
            (voter (get voter context))
            (power (get power context))
            (proposal-id (get proposal-id ranking))
            (rank (get rank ranking))
            (current-tally (default-to
                { first-choice-votes: u0, total-points: u0, eliminated: false }
                (get-vote-tally round-id proposal-id)))
        )
        ;; Store the ranked vote
        (map-set ranked-votes
            { round-id: round-id, voter: voter, proposal-id: proposal-id }
            { rank: rank }
        )

        ;; Calculate points (rank 1 = 5 points, rank 2 = 4 points, etc.)
        (let
            (
                (points (* power (- u6 rank)))
                (new-first-choice (if (is-eq rank u1)
                    (+ (get first-choice-votes current-tally) power)
                    (get first-choice-votes current-tally)))
            )
            ;; Update tally
            (map-set vote-tallies
                { round-id: round-id, proposal-id: proposal-id }
                {
                    first-choice-votes: new-first-choice,
                    total-points: (+ (get total-points current-tally) points),
                    eliminated: false
                }
            )
        )
        context
    )
)

;; Approve winning proposal and set up escrow
(define-private (approve-winning-proposal (proposal-id uint) (remaining-budget uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) remaining-budget))
            (requested (get requested-amount proposal))
        )
        (if (<= requested remaining-budget)
            (begin
                ;; Update proposal status
                (map-set proposals
                    { proposal-id: proposal-id }
                    (merge proposal { status: "approved" })
                )
                ;; Set up escrow
                (map-set project-escrow
                    { proposal-id: proposal-id }
                    {
                        amount: requested,
                        released: false,
                        release-block: u0
                    }
                )
                (- remaining-budget requested)
            )
            remaining-budget
        )
    )
)
