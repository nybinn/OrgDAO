;; title: OrgDAO
;; version: 1.0.0
;; summary: Institutional governance protocol for organizational policy adoption
;; description: Enables stakeholder voting on proposals with execution timelocks for strategic planning decisions

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-passed (err u104))
(define-constant err-timelock-active (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-invalid-parameters (err u108))
(define-constant err-not-stakeholder (err u109))

;; Voting parameters
(define-constant voting-period u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant timelock-period u432) ;; ~3 days in blocks
(define-constant quorum-threshold u50) ;; 50% of total voting power must participate
(define-constant approval-threshold u66) ;; 66% approval needed to pass

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var total-voting-power uint u0)

;; data maps

;; Stakeholder registry with voting power
(define-map stakeholders
    principal
    {
        voting-power: uint,
        is-active: bool,
        joined-at: uint
    }
)

;; Proposals
(define-map proposals
    uint ;; proposal-id
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        created-at: uint,
        voting-ends-at: uint,
        execution-delay: uint,
        votes-for: uint,
        votes-against: uint,
        total-votes: uint,
        executed: bool,
        passed: bool,
        action-type: (string-ascii 64)
    }
)

;; Track individual votes
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote-power: uint,
        support: bool,
        voted-at: uint
    }
)

;; Proposal execution queue
(define-map execution-queue
    uint ;; proposal-id
    {
        executable-at: uint,
        queued: bool
    }
)

;; read only functions

;; Get stakeholder information
(define-read-only (get-stakeholder (address principal))
    (map-get? stakeholders address)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get execution queue status
(define-read-only (get-execution-status (proposal-id uint))
    (map-get? execution-queue proposal-id)
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get total voting power
(define-read-only (get-total-voting-power)
    (ok (var-get total-voting-power))
)

;; Check if proposal has reached quorum
(define-read-only (has-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-power (var-get total-voting-power))
                (votes-cast (get total-votes proposal))
            )
            (ok (>= (* votes-cast u100) (* total-power quorum-threshold)))
        )
        (err err-not-found)
    )
)

;; Check if proposal has passed
(define-read-only (is-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (votes-for (get votes-for proposal))
                (total-votes (get total-votes proposal))
            )
            (if (> total-votes u0)
                (ok (>= (* votes-for u100) (* total-votes approval-threshold)))
                (ok false)
            )
        )
        (err err-not-found)
    )
)

;; Check if proposal voting has ended
(define-read-only (is-voting-ended (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok (>= stacks-block-height (get voting-ends-at proposal)))
        (err err-not-found)
    )
)

;; Check if proposal is executable
(define-read-only (is-executable (proposal-id uint))
    (match (map-get? execution-queue proposal-id)
        queue-data
        (if (get queued queue-data)
            (ok (>= stacks-block-height (get executable-at queue-data)))
            (ok false)
        )
        (ok false)
    )
)

;; public functions

;; Register a new stakeholder
(define-public (register-stakeholder (address principal) (voting-power uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> voting-power u0) err-invalid-parameters)

        (match (map-get? stakeholders address)
            existing-stakeholder
            ;; Update existing stakeholder
            (begin
                (map-set stakeholders address
                    {
                        voting-power: voting-power,
                        is-active: true,
                        joined-at: (get joined-at existing-stakeholder)
                    }
                )
                (var-set total-voting-power
                    (+ (- (var-get total-voting-power) (get voting-power existing-stakeholder)) voting-power)
                )
                (ok true)
            )
            ;; Add new stakeholder
            (begin
                (map-set stakeholders address
                    {
                        voting-power: voting-power,
                        is-active: true,
                        joined-at: stacks-block-height
                    }
                )
                (var-set total-voting-power (+ (var-get total-voting-power) voting-power))
                (ok true)
            )
        )
    )
)

;; Deactivate a stakeholder
(define-public (deactivate-stakeholder (address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (match (map-get? stakeholders address)
            stakeholder
            (begin
                (map-set stakeholders address
                    (merge stakeholder {is-active: false})
                )
                (var-set total-voting-power
                    (- (var-get total-voting-power) (get voting-power stakeholder))
                )
                (ok true)
            )
            err-not-found
        )
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (action-type (string-ascii 64))
)
    (let
        (
            (stakeholder (unwrap! (map-get? stakeholders tx-sender) err-not-stakeholder))
            (proposal-id (+ (var-get proposal-count) u1))
        )
        (asserts! (get is-active stakeholder) err-unauthorized)
        (asserts! (> (len title) u0) err-invalid-parameters)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                created-at: stacks-block-height,
                voting-ends-at: (+ stacks-block-height voting-period),
                execution-delay: timelock-period,
                votes-for: u0,
                votes-against: u0,
                total-votes: u0,
                executed: false,
                passed: false,
                action-type: action-type
            }
        )

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (stakeholder (unwrap! (map-get? stakeholders tx-sender) err-not-stakeholder))
            (voter-power (get voting-power stakeholder))
        )
        ;; Validations
        (asserts! (get is-active stakeholder) err-unauthorized)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)
        (asserts! (< stacks-block-height (get voting-ends-at proposal)) err-proposal-expired)

        ;; Record vote
        (map-set votes
            {proposal-id: proposal-id, voter: tx-sender}
            {
                vote-power: voter-power,
                support: support,
                voted-at: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal
                {
                    votes-for: (if support
                        (+ (get votes-for proposal) voter-power)
                        (get votes-for proposal)
                    ),
                    votes-against: (if support
                        (get votes-against proposal)
                        (+ (get votes-against proposal) voter-power)
                    ),
                    total-votes: (+ (get total-votes proposal) voter-power)
                }
            )
        )

        (ok true)
    )
)

;; Finalize voting and queue for execution if passed
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voting-ended (unwrap! (is-voting-ended proposal-id) err-proposal-expired))
            (has-quorum-result (unwrap! (has-quorum proposal-id) err-not-found))
            (is-passed (unwrap! (is-proposal-passed proposal-id) err-not-found))
        )
        ;; Validations
        (asserts! voting-ended err-proposal-expired)
        (asserts! (not (get executed proposal)) err-already-executed)

        ;; Update proposal status
        (map-set proposals proposal-id
            (merge proposal {passed: (and has-quorum-result is-passed)})
        )

        ;; Queue for execution if passed
        (if (and has-quorum-result is-passed)
            (begin
                (map-set execution-queue proposal-id
                    {
                        executable-at: (+ stacks-block-height (get execution-delay proposal)),
                        queued: true
                    }
                )
                (ok true)
            )
            (ok false)
        )
    )
)

;; Execute a proposal after timelock
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (queue-data (unwrap! (map-get? execution-queue proposal-id) err-proposal-not-passed))
            (executable (unwrap! (is-executable proposal-id) err-timelock-active))
        )
        ;; Validations
        (asserts! (get passed proposal) err-proposal-not-passed)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (get queued queue-data) err-proposal-not-passed)
        (asserts! executable err-timelock-active)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal {executed: true})
        )

        ;; Remove from queue
        (map-delete execution-queue proposal-id)

        (ok true)
    )
)

;; Cancel a proposal (only by owner in emergency)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get executed proposal)) err-already-executed)

        (map-delete proposals proposal-id)
        (map-delete execution-queue proposal-id)

        (ok true)
    )
)

;; Initialize contract with initial stakeholders (optional, can be called once)
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        ;; Contract owner starts as a stakeholder
        (try! (register-stakeholder contract-owner u100))
        (ok true)
    )
)
