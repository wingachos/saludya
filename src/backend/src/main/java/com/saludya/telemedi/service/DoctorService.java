package com.saludya.telemedi.service;
import com.saludya.telemedi.exception.NotFoundException;
import com.saludya.telemedi.model.Doctor;
import com.saludya.telemedi.repository.DoctorRepository;
import org.springframework.stereotype.Service;
import java.util.List;
import java.util.Optional;
@Service
public class DoctorService {
    private final DoctorRepository repository;
    public DoctorService(DoctorRepository repository){this.repository=repository;}
    public List<Doctor> findAll(){return repository.findAll();}
    public Optional<Doctor> findOptional(String id){return repository.findById(id);}
    public Doctor findById(String id){return repository.findById(id).orElseThrow(()->new NotFoundException("Doctor no encontrado: "+id));}
    public Doctor save(Doctor doctor){return repository.save(doctor);}
    public void delete(String id){if(!repository.existsById(id))throw new NotFoundException("Doctor no encontrado: "+id); repository.deleteById(id);}
}
