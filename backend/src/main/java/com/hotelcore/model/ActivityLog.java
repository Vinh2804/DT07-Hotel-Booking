package com.hotelcore.model;

import jakarta.persistence.*;

import java.time.LocalDateTime;

/**
 * UC-23. Nhat ky thao tac he thong - CHI DUOC THEM (DB chan UPDATE/DELETE/TRUNCATE),
 * nen trong code chi goi insert, khong goi update/delete cho entity nay.
 * detail luu kieu jsonb; ip_address luu kieu inet - map tam thoi thanh String cho don gian,
 * neu can thao tac JSON that su thi dung them thu vien hypersistence-utils.
 */
@Entity
@Table(name = "activity_logs")
public class ActivityLog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "log_id")
    private Long logId;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "account_id")
    private Account account;

    @Column(nullable = false, length = 50)
    private String action;

    @Column(name = "entity_type", length = 50)
    private String entityType;

    @Column(name = "entity_id")
    private Long entityId;

    @Column(columnDefinition = "jsonb")
    private String detail;

    @Column(name = "ip_address", columnDefinition = "inet")
    private String ipAddress;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getLogId() { return logId; }
    public void setLogId(Long logId) { this.logId = logId; }

    public Account getAccount() { return account; }
    public void setAccount(Account account) { this.account = account; }

    public String getAction() { return action; }
    public void setAction(String action) { this.action = action; }

    public String getEntityType() { return entityType; }
    public void setEntityType(String entityType) { this.entityType = entityType; }

    public Long getEntityId() { return entityId; }
    public void setEntityId(Long entityId) { this.entityId = entityId; }

    public String getDetail() { return detail; }
    public void setDetail(String detail) { this.detail = detail; }

    public String getIpAddress() { return ipAddress; }
    public void setIpAddress(String ipAddress) { this.ipAddress = ipAddress; }

    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
