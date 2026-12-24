package com.hotelcore.model;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * BR56-BR60; UC-11. unit_price co the de trong khi tao moi: DB co trigger tu dong lay
 * services.current_price luc INSERT (BR58), nen o Java chi set unit_price khi can CHOT gia
 * thu cong (vd khuyen mai rieng), con lai de null va doc lai ban ghi sau khi luu.
 */
@Entity
@Table(name = "service_usages")
public class ServiceUsage {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "usage_id")
    private Long usageId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reservation_room_id", nullable = false)
    private ReservationRoom reservationRoom;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "service_id", nullable = false)
    private Service service;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "employee_id")
    private Employee employee;

    @Column(nullable = false, precision = 10, scale = 2)
    private BigDecimal quantity;

    @Column(name = "unit_price", precision = 15, scale = 0)
    private BigDecimal unitPrice;

    @CreationTimestamp
    @Column(name = "usage_time", nullable = false, updatable = false)
    private LocalDateTime usageTime;

    @Column(columnDefinition = "TEXT")
    private String note;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getUsageId() { return usageId; }
    public void setUsageId(Long usageId) { this.usageId = usageId; }

    public ReservationRoom getReservationRoom() { return reservationRoom; }
    public void setReservationRoom(ReservationRoom reservationRoom) { this.reservationRoom = reservationRoom; }

    public Service getService() { return service; }
    public void setService(Service service) { this.service = service; }

    public Employee getEmployee() { return employee; }
    public void setEmployee(Employee employee) { this.employee = employee; }

    public BigDecimal getQuantity() { return quantity; }
    public void setQuantity(BigDecimal quantity) { this.quantity = quantity; }

    public BigDecimal getUnitPrice() { return unitPrice; }
    public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }

    public LocalDateTime getUsageTime() { return usageTime; }
    public void setUsageTime(LocalDateTime usageTime) { this.usageTime = usageTime; }

    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }
}
