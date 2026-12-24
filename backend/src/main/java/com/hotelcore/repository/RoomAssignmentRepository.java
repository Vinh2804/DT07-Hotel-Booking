package com.hotelcore.repository;

import com.hotelcore.model.RoomAssignment;
import java.util.Collection;
import java.util.List;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.data.jpa.repository.JpaRepository;

public interface RoomAssignmentRepository extends JpaRepository<RoomAssignment, Long> {

    @Query("select a from RoomAssignment a where a.reservationRoom.reservationRoomId in :ids and a.assignedTo is null")
    List<RoomAssignment> findOpenByLines(@Param("ids") Collection<Long> ids);
}
