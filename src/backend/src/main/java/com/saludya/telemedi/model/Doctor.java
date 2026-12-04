package com.saludya.telemedi.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.*;

@Entity
@Table(name = "doctors")
public class Doctor {
    @Id @Column(length = 80)
    private String id;
    @NotBlank @Column(nullable = false) private String name;
    @NotBlank @Column(nullable = false) private String specialty;
    @DecimalMin("0.0") @DecimalMax("5.0") @Column(nullable = false) private double rating = 5.0;
    private String nextSlot;
    private String photoUrl;
    private String location;
    @Column(nullable = false) private boolean verified = true;

    protected Doctor() {}
    public Doctor(String id, String name, String specialty, double rating, String nextSlot, String photoUrl, String location, boolean verified) {
        this.id=id; this.name=name; this.specialty=specialty; this.rating=rating; this.nextSlot=nextSlot; this.photoUrl=photoUrl; this.location=location; this.verified=verified;
    }
    public String getId(){return id;} public void setId(String v){id=v;}
    public String getName(){return name;} public void setName(String v){name=v;}
    public String getSpecialty(){return specialty;} public void setSpecialty(String v){specialty=v;}
    public double getRating(){return rating;} public void setRating(double v){rating=v;}
    public String getNextSlot(){return nextSlot;} public void setNextSlot(String v){nextSlot=v;}
    public String getPhotoUrl(){return photoUrl;} public void setPhotoUrl(String v){photoUrl=v;}
    public String getLocation(){return location;} public void setLocation(String v){location=v;}
    public boolean isVerified(){return verified;} public void setVerified(boolean v){verified=v;}
}
