package com.hotelcore.repository;

import com.hotelcore.model.Room;
import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.data.jpa.repository.JpaRepository;

public interface RoomRepository extends JpaRepository<Room, Long> {

    /** Phòng vật lý còn dùng được của một loại phòng: không có khách đang ở, không bị dòng đặt khác giữ trong khoảng ngày. */
    @Query("select r from Room r where r.roomType.roomTypeId = :typeId and r.roomStatus = 'ACTIVE' "
            + "and not exists (select 1 from RoomAssignment a where a.room.roomId = r.roomId and a.assignedTo is null) "
            + "and not exists (select 1 from ReservationRoom rr where rr.room.roomId = r.roomId "
            + "and rr.roomBookingStatus = 'ACTIVE' and rr.checkinDate < :checkOut and rr.checkoutDate > :checkIn "
            + "and rr.reservationRoomId <> :selfId) "
            + "order by r.roomNumber")
    List<Room> findFreeRooms(@Param("typeId") Long typeId, @Param("checkIn") LocalDate checkIn,
                             @Param("checkOut") LocalDate checkOut, @Param("selfId") Long selfId);

    @Query("select count(a) from RoomAssignment a where a.room.roomId = :roomId and a.assignedTo is null")
    long countOpenAssignments(@Param("roomId") Long roomId);
}
