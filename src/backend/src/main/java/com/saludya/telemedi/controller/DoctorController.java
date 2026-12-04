package com.saludya.telemedi.controller;
import com.saludya.telemedi.model.Doctor;
import com.saludya.telemedi.service.DoctorService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import java.util.List;
@RestController @RequestMapping("/api/doctors")
public class DoctorController {
    private final DoctorService service;
    public DoctorController(DoctorService service){this.service=service;}
    @GetMapping public List<Doctor> all(){return service.findAll();}
    @GetMapping("/{id}") public Doctor one(@PathVariable String id){return service.findById(id);}
    @PostMapping @ResponseStatus(HttpStatus.CREATED) @PreAuthorize("hasRole('admin')") public Doctor create(@Valid @RequestBody Doctor doctor){return service.save(doctor);}
    @PutMapping("/{id}") @PreAuthorize("hasRole('admin')") public Doctor update(@PathVariable String id,@Valid @RequestBody Doctor doctor){doctor.setId(id);return service.save(doctor);}
    @DeleteMapping("/{id}") @ResponseStatus(HttpStatus.NO_CONTENT) @PreAuthorize("hasRole('admin')") public void delete(@PathVariable String id){service.delete(id);}
}
