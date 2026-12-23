package com.hotelcore.model;

import jakarta.persistence.*;

/**
 * BR20; UC-13. Danh sach khach luu tru thuc te cua 1 phong dat.
 * Toi da 1 nguoi is_representative = true cho moi reservation_room (unique index o DB).
 * DB co trigger kiem tra tong so khach khong vuot suc chua cua loai phong (BR20).
 */
@Entity
@Table(name = "reservation_guests")
public class ReservationGuest {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "reservation_guest_id")
    private Long reservationGuestId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reservation_room_id", nullable = false)
    private ReservationRoom reservationRoom;

    @Column(name = "full_name", nullable = false, length = 150)
    private String fullName;

    @Column(name = "identity_number", length = 30)
    private String identityNumber;

    @Column(length = 20)
    private String phone;

    @Column(name = "is_representative", nullable = false)
    private Boolean isRepresentative = false;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getReservationGuestId() { return reservationGuestId; }
    public void setReservationGuestId(Long reservationGuestId) { this.reservationGuestId = reservationGuestId; }

    public ReservationRoom getReservationRoom() { return reservationRoom; }
    public void setReservationRoom(ReservationRoom reservationRoom) { this.reservationRoom = reservationRoom; }

    public String getFullName() { return fullName; }
    public void setFullName(String fullName) { this.fullName = fullName; }

    public String getIdentityNumber() { return identityNumber; }
    public void setIdentityNumber(String identityNumber) { this.identityNumber = identityNumber; }

    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }

    public Boolean getIsRepresentative() { return isRepresentative; }
    public void setIsRepresentative(Boolean isRepresentative) { this.isRepresentative = isRepresentative; }
}
