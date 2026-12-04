package com.saludya.telemedi.view;

import java.time.LocalDate;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record CreateAppointmentRequest(
    @NotBlank String doctorId,
    @NotBlank String doctorName,
    @NotBlank String specialty,
    @DecimalMin("0.0") @DecimalMax("5.0") double rating,
    String nextSlot,
    String photoUrl,
    String location,
    boolean verified,
    @NotNull LocalDate appointmentDate,
    @NotBlank @Size(max=32) String time,
    @NotBlank @Size(max=1000) String reason,
    @NotBlank @Size(max=40) String mode
) {}
