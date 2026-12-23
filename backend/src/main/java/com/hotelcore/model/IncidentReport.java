package com.hotelcore.model;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.LocalDateTime;

/**
 * UC-12. incident_type: DAMAGE, COMPLAINT, SPECIAL_REQUEST, SECURITY, OTHER.
 * severity: LOW, MEDIUM, HIGH. incident_status: OPEN, IN_PROGRESS, RESOLVED, CLOSED.
 */
@Entity
@Table(name = "incident_reports")
public class IncidentReport {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "incident_id")
    private Long incidentId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reservation_id", nullable = false)
    private Reservation reservation;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "reservation_room_id")
    private ReservationRoom reservationRoom;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "reported_by")
    private Employee reportedBy;

    @Column(name = "incident_type", nullable = false, length = 30)
    private String incidentType;

    @Column(nullable = false, length = 10)
    private String severity = "LOW";

    @Column(nullable = false, columnDefinition = "TEXT")
    private String description;

    @Column(name = "incident_status", nullable = false, length = 20)
    private String incidentStatus = "OPEN";

    @CreationTimestamp
    @Column(name = "reported_at", nullable = false, updatable = false)
    private LocalDateTime reportedAt;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "resolved_by")
    private Employee resolvedBy;

    @Column(name = "resolved_at")
    private LocalDateTime resolvedAt;

    @Column(name = "resolution_note", columnDefinition = "TEXT")
    private String resolutionNote;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getIncidentId() { return incidentId; }
    public void setIncidentId(Long incidentId) { this.incidentId = incidentId; }

    public Reservation getReservation() { return reservation; }
    public void setReservation(Reservation reservation) { this.reservation = reservation; }

    public ReservationRoom getReservationRoom() { return reservationRoom; }
    public void setReservationRoom(ReservationRoom reservationRoom) { this.reservationRoom = reservationRoom; }

    public Employee getReportedBy() { return reportedBy; }
    public void setReportedBy(Employee reportedBy) { this.reportedBy = reportedBy; }

    public String getIncidentType() { return incidentType; }
    public void setIncidentType(String incidentType) { this.incidentType = incidentType; }

    public String getSeverity() { return severity; }
    public void setSeverity(String severity) { this.severity = severity; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public String getIncidentStatus() { return incidentStatus; }
    public void setIncidentStatus(String incidentStatus) { this.incidentStatus = incidentStatus; }

    public LocalDateTime getReportedAt() { return reportedAt; }
    public void setReportedAt(LocalDateTime reportedAt) { this.reportedAt = reportedAt; }

    public Employee getResolvedBy() { return resolvedBy; }
    public void setResolvedBy(Employee resolvedBy) { this.resolvedBy = resolvedBy; }

    public LocalDateTime getResolvedAt() { return resolvedAt; }
    public void setResolvedAt(LocalDateTime resolvedAt) { this.resolvedAt = resolvedAt; }

    public String getResolutionNote() { return resolutionNote; }
    public void setResolutionNote(String resolutionNote) { this.resolutionNote = resolutionNote; }
}
