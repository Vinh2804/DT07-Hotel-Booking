package com.hotelcore.model;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.LocalDateTime;

/**
 * BR66; UC-18, TC21. handover_status: PENDING, RECEIVED, CANCELLED.
 * DB rang buoc: received_by phai khac handed_by, va khi RECEIVED thi received_by/received_at
 * bat buoc phai co gia tri.
 */
@Entity
@Table(name = "handover_records")
public class HandoverRecord {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "handover_id")
    private Long handoverId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reservation_id", nullable = false)
    private Reservation reservation;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "handed_by", nullable = false)
    private Employee handedBy;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "received_by")
    private Employee receivedBy;

    @CreationTimestamp
    @Column(name = "handover_time", nullable = false, updatable = false)
    private LocalDateTime handoverTime;

    @Column(name = "received_at")
    private LocalDateTime receivedAt;

    @Column(name = "handover_status", nullable = false, length = 20)
    private String handoverStatus = "PENDING";

    @Column(columnDefinition = "TEXT")
    private String note;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getHandoverId() { return handoverId; }
    public void setHandoverId(Long handoverId) { this.handoverId = handoverId; }

    public Reservation getReservation() { return reservation; }
    public void setReservation(Reservation reservation) { this.reservation = reservation; }

    public Employee getHandedBy() { return handedBy; }
    public void setHandedBy(Employee handedBy) { this.handedBy = handedBy; }

    public Employee getReceivedBy() { return receivedBy; }
    public void setReceivedBy(Employee receivedBy) { this.receivedBy = receivedBy; }

    public LocalDateTime getHandoverTime() { return handoverTime; }
    public void setHandoverTime(LocalDateTime handoverTime) { this.handoverTime = handoverTime; }

    public LocalDateTime getReceivedAt() { return receivedAt; }
    public void setReceivedAt(LocalDateTime receivedAt) { this.receivedAt = receivedAt; }

    public String getHandoverStatus() { return handoverStatus; }
    public void setHandoverStatus(String handoverStatus) { this.handoverStatus = handoverStatus; }

    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }
}
