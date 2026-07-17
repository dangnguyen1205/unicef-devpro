public class KOR_ProcessBankhistQueueable implements Queueable, Database.AllowsCallouts {

    private String jsonBody;
    private String interfaceMaster;

    public KOR_ProcessBankhistQueueable(String jsonBody, String interfaceMaster) {
        this.jsonBody = jsonBody;
        this.interfaceMaster = interfaceMaster;
    }

    public void execute(QueueableContext context) {
        HttpResponse response = new KOR_IF_UTIL(interfaceMaster).webCallout(null, null, jsonBody, null, 110000, true);
    }
}