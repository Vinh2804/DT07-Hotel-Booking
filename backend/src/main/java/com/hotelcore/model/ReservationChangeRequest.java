package com.hotelcore.model;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * BR26-BR36; UC-07, UC-08. request_type: EXTENSION, ROOM_CHANGE.
 * request_status: PENDING, PROPOSED, APPROVED, REJECTED, CANCELLED.
 */
@Entity
@Table(name = "reservation_change_requests")
public class ReservationChangeRequest {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "request_id")
    private Long requestId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reservation_room_id", nullable = false)
    private ReservationRoom reservationRoom;

    @Column(name = "request_type", nullable = false, length = 20)
    private String requestType;

    @Column(name = "old_checkout")
    private LocalDate oldCheckout;

    @Column(name = "requested_checkout")
    private LocalDate requestedCheckout;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "old_room_id")
    private Room oldRoom;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "proposed_room_id")
    private Room proposedRoom;

    @Column(name = "request_status", nullable = false, length = 20)
    private String requestStatus = "PENDING";

    @Column(name = "price_difference", nullable = false, precision = 15, scale = 0)
    private BigDecimal priceDifference = BigDecimal.ZERO;

    @Column(name = "customer_notified", nullable = false)
    private Boolean customerNotified = false;

    @CreationTimestamp
    @Column(name = "request_time", nullable = false, updatable = false)
    private LocalDateTime requestTime;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "processed_by")
    private Employee processedBy;

    @Column(name = "processed_at")
    private LocalDateTime processedAt;

    @Column(columnDefinition = "TEXT")
    private String note;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getRequestId() { return requestId; }
    public void setRequestId(Long requestId) { this.requestId = requestId; }

    public ReservationRoom getReservationRoom() { return reservationRoom; }
    public void setReservationRoom(ReservationRoom reservationRoom) { this.reservationRoom = reservationRoom; }

    public String getRequestType() { return requestType; }
    public void setRequestType(String requestType) { this.requestType = requestType; }

    public LocalDate getOldCheckout() { return oldCheckout; }
    public void setOldCheckout(LocalDate oldCheckout) { this.oldCheckout = oldCheckout; }

    public LocalDate getRequestedCheckout() { return requestedCheckout; }
    public void setRequestedCheckout(LocalDate requestedCheckout) { this.requestedCheckout = requestedCheckout; }

    public Room getOldRoom() { return oldRoom; }
    public void setOldRoom(Room oldRoom) { this.oldRoom = oldRoom; }

    public Room getProposedRoom() { return proposedRoom; }
    public void setProposedRoom(Room proposedRoom) { this.proposedRoom = proposedRoom; }

    public String getRequestStatus() { return requestStatus; }
    public void setRequestStatus(String requestStatus) { this.requestStatus = requestStatus; }

    public BigDecimal getPriceDifference() { return priceDifference; }
    public void setPriceDifference(BigDecimal priceDifference) { this.priceDifference = priceDifference; }

    public Boolean getCustomerNotified() { return customerNotified; }
    public void setCustomerNotified(Boolean customerNotified) { this.customerNotified = customerNotified; }

    public LocalDateTime getRequestTime() { return requestTime; }
    public void setRequestTime(LocalDateTime requestTime) { this.requestTime = requestTime; }

    public Employee getProcessedBy() { return processedBy; }
    public void setProcessedBy(Employee processedBy) { this.processedBy = processedBy; }

    public LocalDateTime getProcessedAt() { return processedAt; }
    public void setProcessedAt(LocalDateTime processedAt) { this.processedAt = processedAt; }

    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }
}
