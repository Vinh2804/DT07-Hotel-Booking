package com.hotelcore.model;

import jakarta.persistence.*;

import java.time.LocalDateTime;

/**
 * BR21, BR37; UC-17. Ghi nhan phong VAT LY thuc te (khac voi reservation_rooms la cam ket dat truoc).
 * assigned_to = null nghia la dang o. DB co EXCLUDE USING gist chong chong gio tren cung 1 room.
 */
@Entity
@Table(name = "room_assignments")
public class RoomAssignment {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "assignment_id")
    private Long assignmentId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reservation_room_id", nullable = false)
    private ReservationRoom reservationRoom;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "room_id", nullable = false)
    private Room room;

    @Column(name = "assigned_from", nullable = false)
    private LocalDateTime assignedFrom;

    @Column(name = "assigned_to")
    private LocalDateTime assignedTo;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "assigned_by")
    private Employee assignedBy;

    @Column(name = "assignment_note", columnDefinition = "TEXT")
    private String assignmentNote;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getAssignmentId() { return assignmentId; }
    public void setAssignmentId(Long assignmentId) { this.assignmentId = assignmentId; }

    public ReservationRoom getReservationRoom() { return reservationRoom; }
    public void setReservationRoom(ReservationRoom reservationRoom) { this.reservationRoom = reservationRoom; }

    public Room getRoom() { return room; }
    public void setRoom(Room room) { this.room = room; }

    public LocalDateTime getAssignedFrom() { return assignedFrom; }
    public void setAssignedFrom(LocalDateTime assignedFrom) { this.assignedFrom = assignedFrom; }

    public LocalDateTime getAssignedTo() { return assignedTo; }
    public void setAssignedTo(LocalDateTime assignedTo) { this.assignedTo = assignedTo; }

    public Employee getAssignedBy() { return assignedBy; }
    public void setAssignedBy(Employee assignedBy) { this.assignedBy = assignedBy; }

    public String getAssignmentNote() { return assignmentNote; }
    public void setAssignmentNote(String assignmentNote) { this.assignmentNote = assignmentNote; }
}
