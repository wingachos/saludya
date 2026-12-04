package com.saludya.telemedi.repository;
import com.saludya.telemedi.model.Doctor;
import org.springframework.data.jpa.repository.JpaRepository;
public interface DoctorRepository extends JpaRepository<Doctor, String> {}
