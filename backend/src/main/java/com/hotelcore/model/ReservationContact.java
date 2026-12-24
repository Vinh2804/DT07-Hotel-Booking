package com.hotelcore.model;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;

import java.time.LocalDateTime;

/** UC-06. Lich su cac lan le tan lien he xac nhan/nhac khach truoc ngay nhan phong. */
@Entity
@Table(name = "reservation_contacts")
public class ReservationContact {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "contact_id")
    private Long contactId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reservation_id", nullable = false)
    private Reservation reservation;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "employee_id", nullable = false)
    private Employee employee;

    @CreationTimestamp
    @Column(name = "contact_time", nullable = false, updatable = false)
    private LocalDateTime contactTime;

    @Column(name = "contact_method", nullable = false, length = 20)
    private String contactMethod;

    @Column(name = "contact_result", nullable = false, length = 30)
    private String contactResult;

    @Column(columnDefinition = "TEXT")
    private String note;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getContactId() { return contactId; }
    public void setContactId(Long contactId) { this.contactId = contactId; }

    public Reservation getReservation() { return reservation; }
    public void setReservation(Reservation reservation) { this.reservation = reservation; }

    public Employee getEmployee() { return employee; }
    public void setEmployee(Employee employee) { this.employee = employee; }

    public LocalDateTime getContactTime() { return contactTime; }
    public void setContactTime(LocalDateTime contactTime) { this.contactTime = contactTime; }

    public String getContactMethod() { return contactMethod; }
    public void setContactMethod(String contactMethod) { this.contactMethod = contactMethod; }

    public String getContactResult() { return contactResult; }
    public void setContactResult(String contactResult) { this.contactResult = contactResult; }

    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }
}
