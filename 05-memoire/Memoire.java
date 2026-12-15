public class Memoire {

    record Prix(int centimes, int devise) {}

    public static void main(String[] args) {
        Prix[] prix = new Prix[5_000_000];
        for (int i = 0; i < prix.length; i++) {
            prix[i] = new Prix(i, 978);
        }
        System.gc();
        Runtime r = Runtime.getRuntime();
        long mo = (r.totalMemory() - r.freeMemory()) / 1_000_000;
        System.out.println("5 millions d'objets : " + mo + " Mo (" + prix.length + ")");
    }
}
