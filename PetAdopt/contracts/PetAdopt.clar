;; PetAdopt - A Pet Adoption Registry and Verification System
;; This contract allows shelters and adopters to register pet adoptions on the blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-adopter (err u104))
(define-constant err-already-approved (err u105))
(define-constant err-not-approved (err u106))

;; Data Variables
(define-data-var adoption-counter uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map adoptions
    uint
    {
        shelter: principal,
        adopter: principal,
        pet-details: (string-utf8 500),
        adoption-date: uint,
        pet-name: (string-utf8 100),
        approved-by-shelter: bool,
        approved-by-adopter: bool,
        active: bool
    }
)

(define-map user-adoptions
    principal
    (list 10 uint)
)

(define-map adoption-references
    uint
    (list 5 principal)
)

;; Read-only functions
(define-read-only (get-adoption (adoption-id uint))
    (map-get? adoptions adoption-id)
)

(define-read-only (get-user-adoptions (user principal))
    (default-to (list) (map-get? user-adoptions user))
)

(define-read-only (get-adoption-references (adoption-id uint))
    (default-to (list) (map-get? adoption-references adoption-id))
)

(define-read-only (get-adoption-counter)
    (ok (var-get adoption-counter))
)

(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

(define-read-only (is-adoption-fully-approved (adoption-id uint))
    (match (map-get? adoptions adoption-id)
        adoption-data (ok (and (get approved-by-shelter adoption-data) 
                               (get approved-by-adopter adoption-data)))
        (err err-not-found)
    )
)

;; Private functions
(define-private (is-party (adoption-id uint) (user principal))
    (match (map-get? adoptions adoption-id)
        adoption-data (or (is-eq user (get shelter adoption-data))
                          (is-eq user (get adopter adoption-data)))
        false
    )
)

(define-private (add-adoption-to-user (user principal) (adoption-id uint))
    (let
        (
            (current-adoptions (default-to (list) (map-get? user-adoptions user)))
        )
        (map-set user-adoptions user (unwrap-panic (as-max-len? (append current-adoptions adoption-id) u10)))
    )
)

;; Public functions
(define-public (create-adoption 
    (adopter principal)
    (pet-details (string-utf8 500))
    (pet-name (string-utf8 100))
)
    (let
        (
            (new-adoption-id (+ (var-get adoption-counter) u1))
            (shelter tx-sender)
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (not (is-eq shelter adopter)) err-invalid-adopter)
        
        (map-set adoptions new-adoption-id {
            shelter: shelter,
            adopter: adopter,
            pet-details: pet-details,
            adoption-date: stacks-block-height,
            pet-name: pet-name,
            approved-by-shelter: true,
            approved-by-adopter: false,
            active: true
        })
        
        (add-adoption-to-user shelter new-adoption-id)
        (add-adoption-to-user adopter new-adoption-id)
        
        (var-set adoption-counter new-adoption-id)
        (ok new-adoption-id)
    )
)

(define-public (approve-adoption (adoption-id uint))
    (let
        (
            (adoption-data (unwrap! (map-get? adoptions adoption-id) err-not-found))
            (approver tx-sender)
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-party adoption-id approver) err-not-authorized)
        
        (if (is-eq approver (get shelter adoption-data))
            (begin
                (asserts! (not (get approved-by-shelter adoption-data)) err-already-approved)
                (map-set adoptions adoption-id (merge adoption-data { approved-by-shelter: true }))
                (ok true)
            )
            (begin
                (asserts! (not (get approved-by-adopter adoption-data)) err-already-approved)
                (map-set adoptions adoption-id (merge adoption-data { approved-by-adopter: true }))
                (ok true)
            )
        )
    )
)

(define-public (add-reference (adoption-id uint) (reference principal))
    (let
        (
            (adoption-data (unwrap! (map-get? adoptions adoption-id) err-not-found))
            (current-references (default-to (list) (map-get? adoption-references adoption-id)))
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-party adoption-id tx-sender) err-not-authorized)
        (asserts! (and (get approved-by-shelter adoption-data) 
                      (get approved-by-adopter adoption-data)) err-not-approved)
        
        (map-set adoption-references adoption-id 
            (unwrap-panic (as-max-len? (append current-references reference) u5)))
        (ok true)
    )
)

(define-public (deactivate-adoption (adoption-id uint))
    (let
        (
            (adoption-data (unwrap! (map-get? adoptions adoption-id) err-not-found))
        )
        (asserts! (is-party adoption-id tx-sender) err-not-authorized)
        (asserts! (get active adoption-data) err-not-found)
        
        (map-set adoptions adoption-id (merge adoption-data { active: false }))
        (ok true)
    )
)

;; Admin functions
(define-public (toggle-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok (var-get contract-paused))
    )
)