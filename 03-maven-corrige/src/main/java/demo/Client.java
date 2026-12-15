package demo;

import lombok.Data;

@Data
public class Client {
    private String nom;
    private String email;

    public static void main(String[] args) {
        Client c = new Client();
        c.setNom("Amina");
        System.out.println("Client : " + c.getNom());
    }
}
