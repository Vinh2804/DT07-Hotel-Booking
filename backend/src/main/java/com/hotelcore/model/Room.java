package com.hotelcore.model;

import jakarta.persistence.*;

/** BR09-BR12, BR15; UC-15. Trang thai: ACTIVE, MAINTENANCE, INACTIVE. room_number duy nhat trong 1 hotel. */
@Entity
@Table(name = "rooms")
public class Room {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "room_id")
    private Long roomId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "hotel_id", nullable = false)
    private Hotel hotel;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "room_type_id", nullable = false)
    private RoomType roomType;

    @Column(name = "room_number", nullable = false, length = 20)
    private String roomNumber;

    @Column(name = "floor")
    private Short floor;

    @Column(name = "room_status", nullable = false, length = 20)
    private String roomStatus = "ACTIVE";

    @Column(columnDefinition = "TEXT")
    private String note;

    // ---- getter / setter (viết tay, không dùng Lombok) ----
    public Long getRoomId() { return roomId; }
    public void setRoomId(Long roomId) { this.roomId = roomId; }

    public Hotel getHotel() { return hotel; }
    public void setHotel(Hotel hotel) { this.hotel = hotel; }

    public RoomType getRoomType() { return roomType; }
    public void setRoomType(RoomType roomType) { this.roomType = roomType; }

    public String getRoomNumber() { return roomNumber; }
    public void setRoomNumber(String roomNumber) { this.roomNumber = roomNumber; }

    public Short getFloor() { return floor; }
    public void setFloor(Short floor) { this.floor = floor; }

    public String getRoomStatus() { return roomStatus; }
    public void setRoomStatus(String roomStatus) { this.roomStatus = roomStatus; }

    public String getNote() { return note; }
    public void setNote(String note) { this.note = note; }
}
