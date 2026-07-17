public with sharing class KOR_SyncCallBackController {

    public static Integer pageSize = 100;
    public static Datetime startTime = Datetime.now().addMinutes(-30);
    public static Datetime endTime = Datetime.now();
	
    @AuraEnabled
    public static void syncCallBackData(Integer page) {
        String startParam = startTime.format('yyyyMMddHHmmss');
        String endParam = endTime.format('yyyyMMddHHmmss');

        // JSON body
        String jsonBody = JSON.serialize(new Map<String, String>{
            'format' => 'json',
            'r[created_at]' => startParam + ',' + endParam,
            'timeout' => '3000',
            'page' => String.valueOf(page),
            'start' => String.valueOf((page - 1) * pageSize),
            'limit' => String.valueOf(pageSize),
            'sort' => 'id',
            'dir' => 'DESC'
        });
        HttpResponse res = new KOR_IF_UTIL('IF_CTI_001').webCallout(null, null, jsonBody, null, 10000, true);


        if (res.getStatusCode() == 200) {
            System.debug(res.getBody());
            KOR_IF_SYNC_CALL_BACK.CallbackWrapper payload = (KOR_IF_SYNC_CALL_BACK.CallbackWrapper) JSON.deserialize(res.getBody(), KOR_IF_SYNC_CALL_BACK.CallbackWrapper.class);
            KOR_IF_SYNC_CALL_BACK.syncCases(payload);
            // Chain next page if more records
            Integer nextStart = page * pageSize;
            if (nextStart < Integer.valueOf(payload.total)) {
                syncCallBackData(page + 1);
            }
        }
    }
}