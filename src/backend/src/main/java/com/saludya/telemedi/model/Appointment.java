package com.saludya.telemedi.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.*;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Objects;

@Entity
@Table(name = "appointments")
public class Appointment {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @NotBlank @Column(nullable = false) private String patientId;
    @NotBlank @Column(nullable = false) private String patientName;
    private String patientEmail;
    @ManyToOne(optional = false) @JoinColumn(name="doctor_id", nullable=false) private Doctor doctor;
    @NotNull @Column(nullable = false) private LocalDate appointmentDate;
    @NotBlank @Column(nullable = false) private String time;
    @NotBlank @Column(nullable = false, length=1000) private String reason;
    @NotBlank @Column(nullable = false) private String mode;
    @Column(nullable = false) private String status = "Pendiente";
    @Column(nullable = false, updatable = false) private LocalDateTime createdAt;
    @PrePersist void onCreate(){createdAt=LocalDateTime.now();}

    protected Appointment() {}
    public Appointment(String patientId, String patientName, String patientEmail, Doctor doctor,
                       LocalDate appointmentDate, String time, String reason, String mode) {
        this.patientId=patientId; this.patientName=patientName; this.patientEmail=patientEmail;
        this.doctor=doctor; this.appointmentDate=appointmentDate; this.time=time;
        this.reason=reason; this.mode=mode; this.status="Pendiente";
    }
    public Long getId(){return id;} public String getPatientId(){return patientId;} public void setPatientId(String v){patientId=v;}
    public String getPatientName(){return patientName;} public void setPatientName(String v){patientName=v;}
    public String getPatientEmail(){return patientEmail;} public void setPatientEmail(String v){patientEmail=v;}
    public Doctor getDoctor(){return doctor;} public void setDoctor(Doctor v){doctor=v;}
    public LocalDate getAppointmentDate(){return appointmentDate;} public void setAppointmentDate(LocalDate v){appointmentDate=v;}
    public String getTime(){return time;} public void setTime(String v){time=v;}
    public String getReason(){return reason;} public void setReason(String v){reason=v;}
    public String getMode(){return mode;} public void setMode(String v){mode=v;}
    public String getStatus(){return status;} public void setStatus(String v){status=v;}
    public LocalDateTime getCreatedAt(){return createdAt;}
}
