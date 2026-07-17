global with sharing class KOR_CampaignMem_TriggerHandler extends npsp.TDTM_RunnableMutable {

    public static Boolean isRunning = false;

    private List<CampaignMember> listNew {get;set;}
    private Map<Id, CampaignMember> mapOld {get;set;}

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {
        this.listNew = (List<CampaignMember>) listNew;

        if (listOld != null) {
            this.mapOld = new Map<Id, CampaignMember>((List<CampaignMember>)listOld);
        }

        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert) {
            insertOutboundCase();
        }
    }

    private void insertOutboundCase() {

        if (isRunning) return;
        
        List<Case> listCase = new List<Case>();
        
        List<Group> ownerList = [SELECT Id FROM Group WHERE DeveloperName = 'TM_Outbound'];

        Set<Id> campaignIds = new Set<Id>();
        for (CampaignMember cm : listNew) {
            campaignIds.add(cm.CampaignId);
        }

        Map<Id,Campaign> mapCampaign = new Map<Id,Campaign>([SELECT Id, Name FROM Campaign WHERE Id IN :campaignIds AND Name != 'Call Back']);
        
        for (CampaignMember cm : listNew) {
            if (mapCampaign.containsKey(cm.CampaignId)) {

                listCase.add(
                    new Case(
                        Status = 'New', 
                        //OwnerId = cm.Campaign.OwnerId, 
                        ContactId = cm.ContactId, 
                        sescore__Campaign__c = cm.CampaignId,
                        sescore__Type__c = 'TM Outbound',
                        Subject = 'TM Outbound_' + mapCampaign.get(cm.CampaignId).Name,
                        OwnerId = ownerList.isEmpty() ? null : ownerList.get(0).Id)
                );
            }
        }

        if (!listCase.isEmpty()) insert listCase;
        Integer index = 0;
        for (CampaignMember cm : listNew) {
            if (mapCampaign.containsKey(cm.CampaignId)) {
                cm.KOR_Case__c = listCase.get(index).Id;
                index++;
            }
        }

        isRunning = true;

    }

}