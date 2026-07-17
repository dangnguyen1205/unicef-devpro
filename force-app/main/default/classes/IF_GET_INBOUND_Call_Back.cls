// TODO: Tony Need confirm with Korea Team
public with sharing class IF_GET_INBOUND_Call_Back implements Queueable, Database.AllowsCallouts {

    Integer page;
    Integer pageSize = 100;
    Datetime startTime;
    Datetime endTime;

    public IF_GET_INBOUND_Call_Back(Integer page, Datetime startTime, Datetime endTime) {
        this.page = page;
        this.startTime = startTime;
        this.endTime = endTime;
    }

    public void execute(QueueableContext qc) {
        String startParam = startTime.formatGMT('yyyyMMddHHmmss');
        String endParam = endTime.formatGMT('yyyyMMddHHmmss');
        String endpoint = 'https://devunicef.metahub.co.kr/cbaks?format=json' +
            '&r[created_at]=' + EncodingUtil.urlEncode(startParam + ',' + endParam, 'UTF-8') +
            '&timeout=3000&page=' + page +
            '&start=' + ((page - 1) * pageSize) +
            '&limit=' + pageSize +
            '&sort=id&dir=DESC';

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('GET');
        req.setTimeout(3000);
        req.setHeader('Content-Type', 'application/json');

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            Map<String, Object> json = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            List<Object> cbaks = (List<Object>) json.get('cbaks');
            Integer total = (Integer) json.get('total');

            List<Case> casesToInsert = new List<Case>();
            for (Object record : cbaks) {
                Map<String, Object> rec = (Map<String, Object>) record;

                Case c = new Case();
                c.Subject = 'Call ID: ' + (String)rec.get('call_id');
                c.Description = 'ANI: ' + (String)rec.get('ani') +
                                '\nCID: ' + (String)rec.get('cid') +
                                '\nState: ' + (String)rec.get('state') +
                                '\nDay: ' + (String)rec.get('day');
                c.Status = 'New';
                c.Origin = 'Phone';
                c.KOR_Call_ID__c = (String)rec.get('call_id');
                //c.Phone = (String)rec.get('ani');
                casesToInsert.add(c);
            }

            if (!casesToInsert.isEmpty()) {
                insert casesToInsert;
            }

            // Chain next page if more records
            Integer nextStart = page * pageSize;
            if (nextStart < total) {
                System.enqueueJob(new IF_GET_INBOUND_Call_Back(page + 1, startTime, endTime));
            }
        } else {
            System.debug('Failed API Call: ' + res.getStatus() + ' - ' + res.getBody());
        }
    }
}