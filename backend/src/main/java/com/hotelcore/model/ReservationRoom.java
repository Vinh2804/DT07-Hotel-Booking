package com.hotelcore.model;

import jakarta.persistence.*;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * BR20, BR21, BR25; UC-04, UC-05. 1 dong = 1 phong duoc dat trong 1 reservation (co the nhieu phong/reservation).
 * room = null khi chua phan phong cu the. nightly_price la gia CHOT tai thoi diem dat (khong hoi to khi gia thay doi).
 * DB co EXCLUDE USING gist chong dat trung lich tren cung 1 room khi room_booking_status = ACTIVE (BR21/TC01).
 */
@Entity
@Table(name = "reservation_rooms")
public class ReservationRoom {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "reservation_room_id")
    private Long reservationRoomId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "reservation_id", nullable = false)
    private Reservation reservation;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "room_type_id", nullable = false)
    private RoomType roomType;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "room_id")
    private Room room;

    @Column(name = "guest_count", nullable = false)
    private Short guestCount;

    @Column(name = "nightly_price", nullable = false, precision = 15, scale = 0)
    private BigDecimal nightlyPrice;

    @Column(name = "checkin_date", nullable = false)
    private LocalDate checkinDate;

    @Column(name = "checkout_date", nullable = false)
    private LocalDate checkoutDate;

    @Column(name = "room_booking_status", nullable = false, length = 20)
    private String roomBookingStatus = "ACTIVE";

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getReservationRoomId() { return reservationRoomId; }
    public void setReservationRoomId(Long reservationRoomId) { this.reservationRoomId = reservationRoomId; }

    public Reservation getReservation() { return reservation; }
    public void setReservation(Reservation reservation) { this.reservation = reservation; }

    public RoomType getRoomType() { return roomType; }
    public void setRoomType(RoomType roomType) { this.roomType = roomType; }

    public Room getRoom() { return room; }
    public void setRoom(Room room) { this.room = room; }

    public Short getGuestCount() { return guestCount; }
    public void setGuestCount(Short guestCount) { this.guestCount = guestCount; }

    public BigDecimal getNightlyPrice() { return nightlyPrice; }
    public void setNightlyPrice(BigDecimal nightlyPrice) { this.nightlyPrice = nightlyPrice; }

    public LocalDate getCheckinDate() { return checkinDate; }
    public void setCheckinDate(LocalDate checkinDate) { this.checkinDate = checkinDate; }

    public LocalDate getCheckoutDate() { return checkoutDate; }
    public void setCheckoutDate(LocalDate checkoutDate) { this.checkoutDate = checkoutDate; }

    public String getRoomBookingStatus() { return roomBookingStatus; }
    public void setRoomBookingStatus(String roomBookingStatus) { this.roomBookingStatus = roomBookingStatus; }
}
