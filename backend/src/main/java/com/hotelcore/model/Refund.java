package com.hotelcore.model;

import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * BR52-BR53; UC-10. DB co trigger bat buoc: payment goc phai SUCCESS, va tong refund_amount
 * cho 1 payment khong duoc vuot qua payments.amount -> tang nhanh exception, nen bat tay
 * DataIntegrityViolationException (hoac tuong duong) o service layer de tra loi ro cho nguoi dung.
 * refund_status (gia dinh, tai lieu chua liet ke day du): PENDING, COMPLETED, REJECTED.
 */
@Entity
@Table(name = "refunds")
public class Refund {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "refund_id")
    private Long refundId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "payment_id", nullable = false)
    private Payment payment;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "employee_id")
    private Employee employee;

    @Column(name = "refund_code", nullable = false, unique = true, length = 50)
    private String refundCode;

    @Column(name = "refund_amount", nullable = false, precision = 15, scale = 0)
    private BigDecimal refundAmount;

    @Column(name = "refund_status", nullable = false, length = 20)
    private String refundStatus = "PENDING";

    @CreationTimestamp
    @Column(name = "refund_time", nullable = false, updatable = false)
    private LocalDateTime refundTime;

    @Column(columnDefinition = "TEXT")
    private String reason;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getRefundId() { return refundId; }
    public void setRefundId(Long refundId) { this.refundId = refundId; }

    public Payment getPayment() { return payment; }
    public void setPayment(Payment payment) { this.payment = payment; }

    public Employee getEmployee() { return employee; }
    public void setEmployee(Employee employee) { this.employee = employee; }

    public String getRefundCode() { return refundCode; }
    public void setRefundCode(String refundCode) { this.refundCode = refundCode; }

    public BigDecimal getRefundAmount() { return refundAmount; }
    public void setRefundAmount(BigDecimal refundAmount) { this.refundAmount = refundAmount; }

    public String getRefundStatus() { return refundStatus; }
    public void setRefundStatus(String refundStatus) { this.refundStatus = refundStatus; }

    public LocalDateTime getRefundTime() { return refundTime; }
    public void setRefundTime(LocalDateTime refundTime) { this.refundTime = refundTime; }

    public String getReason() { return reason; }
    public void setReason(String reason) { this.reason = reason; }
}
