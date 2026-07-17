public with sharing class KOR_InboundEvaluationController {

    @AuraEnabled
    public static List<ParentItem> doInit(String evaType, String recordId) {

        // === Query evaluation forms ===
        List<KOR_Evaluation_Form__c> listEvaluationForms = [
            SELECT Id, KOR_Evaluation_Criteria__c, KOR_Evaluation_Details__c,
                   KOR_Evaluation_Items__c, KOR_Main_Category__c, KOR_Evaluation_No__c,
                   (SELECT Id, KOR_Evaluation_Items__c, KOR_Points_Allocation__c 
                    FROM Evaluation_Form_Items__r 
                    ORDER BY KOR_Points_Allocation__c DESC)
            FROM KOR_Evaluation_Form__c
            WHERE KOR_Type__c = :evaType
            ORDER BY KOR_Evaluation_No__c, KOR_Main_Category__c  ASC
        ];

        // === Query existing evaluation points (for checked state) ===
        Map<String, KOR_Evaluation_Points__c> mapPoints = new Map<String, KOR_Evaluation_Points__c>();
        for (KOR_Evaluation_Points__c p : [
            SELECT Id, KOR_Points__c, KOR_Evaluation_Form_Items__c 
            FROM KOR_Evaluation_Points__c 
            WHERE KOR_Case__c = :recordId
        ]) {
            mapPoints.put(p.KOR_Evaluation_Form_Items__c, p);
        }

        // === Group by Main Category ===
        Map<String, ParentItem> parentMap = new Map<String, ParentItem>();

        for (KOR_Evaluation_Form__c form : listEvaluationForms) {
            if (String.isBlank(form.KOR_Main_Category__c)) continue;

            ParentItem parent;
            if (!parentMap.containsKey(form.KOR_Main_Category__c)) {
                parent = new ParentItem();
                parent.no = form.KOR_Evaluation_No__c;
                parent.mainCategory = form.KOR_Main_Category__c;
                parentMap.put(form.KOR_Main_Category__c, parent);
                parent.preMap = new Map<String, PreItem>();
            } else {
                parent = parentMap.get(form.KOR_Main_Category__c);
            }

            PreItem pre;
            if (!parent.preMap.containsKey(form.KOR_Evaluation_Items__c)) {
                pre = new PreItem();
                pre.details = form.KOR_Evaluation_Items__c;
                pre.itemList = new List<Item>();
                parent.preMap.put(form.KOR_Evaluation_Items__c, pre);
            } else {
                pre = parent.preMap.get(form.KOR_Evaluation_Items__c);
            }

            // Build Item under Parent
            Item item = new Item();
            item.criteria = form.KOR_Evaluation_Criteria__c;
            item.details = form.KOR_Evaluation_Details__c;
            item.subList = new List<SubItem>();

            // Build SubItems from related child records
            for (KOR_Evaluation_Form_Items__c fi : form.Evaluation_Form_Items__r) {
                SubItem sub = new SubItem();
                sub.details = fi.KOR_Evaluation_Items__c;
                sub.pointAllocation = fi.KOR_Points_Allocation__c;
                sub.itemId = fi.Id;
                sub.pointId = mapPoints.containsKey(fi.Id) ? mapPoints.get(fi.Id).Id : null;
                sub.isChecked = mapPoints.containsKey(fi.Id) && 
                                (mapPoints.get(fi.Id).KOR_Points__c == fi.KOR_Points_Allocation__c);
                item.subList.add(sub);
            }

            pre.itemList.add(item);
        }

        // === Compute rowspans and display flags ===
        for (ParentItem parent : parentMap.values()) {
            Integer parentRowspan = 0;
            for (Integer i = 0; i < parent.preList.size(); i++) {
                PreItem pre = parent.preList[i];
                Integer preRowspan = 0;

                for (Integer j = 0; j < pre.itemList.size(); j++) {
                    Item item = pre.itemList[j];
                    Integer itemRowspan = item.subList.size();
                    item.rowspan = itemRowspan;

                    for (Integer k = 0; k < item.subList.size(); k++) {
                        SubItem sub = item.subList[k];
                        sub.showParentCell = (i == 0 && j == 0 && k == 0);
                        sub.showPreCell = (j == 0 && k==0);
                        sub.showItemCell = (k == 0);
                    }

                    preRowspan += itemRowspan;
                }

                pre.rowspan = preRowspan;

                parentRowspan += preRowspan;
            }
            parent.rowspan = parentRowspan;
        }

        return parentMap.values();
    }

    @AuraEnabled
    public static CaseInfoWrapper getCaseInfo(Id recordId, String evaType) {
        Case c = [
            SELECT Id, Owner.Name, Contact.Name, KOR_Evaluation_Date__c, KOR_Evaluation_Date_2__c, KOR_Evaluation_Improvement__c
            FROM Case
            WHERE Id = :recordId
            LIMIT 1
        ];

        CaseInfoWrapper info = new CaseInfoWrapper();
        info.ownerName = c.Owner != null ? c.Owner.Name : '';
        info.contactName = c.Contact != null ? c.Contact.Name : '';
        info.createdDate = (evaType == 'Inbound-Standard Table') ? c.KOR_Evaluation_Date__c : c.KOR_Evaluation_Date_2__c;
        info.comment = c.KOR_Evaluation_Improvement__c;
        return info;
    }

    public class CaseInfoWrapper {
        @AuraEnabled public String ownerName;
        @AuraEnabled public String contactName;
        @AuraEnabled public Date createdDate;
        @AuraEnabled public String comment;
    }


    @AuraEnabled
    public static void saveEvaluations(String recordId, List<SubItem> subItems, String evaType, String comment) {
        if (String.isBlank(recordId) || subItems == null) {
            throw new AuraHandledException('Invalid input parameters.');
        }

        System.debug(subItems);

        List<KOR_Evaluation_Points__c> toUpsert = new List<KOR_Evaluation_Points__c>();

        // Build new/updated points
        for (SubItem sub : subItems) {
            if (sub.isChecked == true) {
                KOR_Evaluation_Points__c point = new KOR_Evaluation_Points__c();

                point.KOR_Case__c = recordId;
                point.KOR_Evaluation_Form_Items__c = sub.itemId;
                point.KOR_Points__c = sub.pointAllocation;
                point.Id = sub.pointId;

                toUpsert.add(point);
            }
        }

        Case updateCase = new Case(Id = recordId);
        if (String.isNotBlank(comment)) {
            updateCase.KOR_Evaluation_Improvement__c = comment;
        }
        if (evaType == 'Inbound-Standard Table') {
            updateCase.KOR_Evaluation_Date__c = Date.today();
        } else {
            updateCase.KOR_Evaluation_Date_2__c = Date.today();
        }
        update updateCase;



        // Perform Upsert
        if (!toUpsert.isEmpty()) {
            upsert toUpsert;
        }
    }


    // === Inner Classes ===
    public class ParentItem {
        @AuraEnabled public Decimal no;
        @AuraEnabled public String mainCategory;
        @AuraEnabled public Integer rowspan;
        @AuraEnabled public List<PreItem> preList {
            set;
            get {
                return preMap.values();
            }
        }

        public Map<String, PreItem> preMap;

    }

    public class PreItem {
        @AuraEnabled public String details;
        @AuraEnabled public Integer rowspan;
        @AuraEnabled public List<Item> itemList;
    }

    public class Item {
        @AuraEnabled public String criteria;
        @AuraEnabled public String details;
        @AuraEnabled public Integer rowspan;
        @AuraEnabled public List<SubItem> subList;
    }

    public class SubItem {
        @AuraEnabled public Decimal pointAllocation {get;set;}
        @AuraEnabled public String details{get;set;}
        @AuraEnabled public String pointId{get;set;}
        @AuraEnabled public String itemId{get;set;}
        @AuraEnabled public Boolean isChecked{get;set;}
        @AuraEnabled public Boolean showParentCell{get;set;}
        @AuraEnabled public Boolean showItemCell{get;set;}
        @AuraEnabled public Boolean showPreCell{get;set;}
    }
}