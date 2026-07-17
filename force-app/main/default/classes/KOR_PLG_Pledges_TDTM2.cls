/*
* ===============================================================
* File Name   : KOR_PLG_Pledges_TDTM2.cls
* Author      : Hoyeon.Park
* Date        : 2025.07.18
* Description : 유니세프 한국위원회 전용 정기후원 트리거 핸들러 (Only After Action)
* Modification Log
* ===============================================================
* Ver     Date        Author          Modification
* ===============================================================
* 1.0     2025.07.18  Hoyeon.Park     Create
* ===============================================================
*/

global class KOR_PLG_Pledges_TDTM2 extends npsp.TDTM_RunnableMutable {
    private List<npe03__Recurring_Donation__c>   listNew {get;set;}
    private List<npe03__Recurring_Donation__c>    listOld {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapNew  {get;set;}
    private Map<Id, npe03__Recurring_Donation__c> mapOld  {get;set;}

    private Boolean isAfterInsertActionPass = false;
    private Boolean isAfterUpdateActionPass = false;
    private Boolean isAfterDeleteActionPass = false;

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        this.listNew = (List<npe03__Recurring_Donation__c>) listNew;
        this.listOld = (List<npe03__Recurring_Donation__c>) listOld;

        if (listNew != null) {
            mapNew = new Map<Id, npe03__Recurring_Donation__c>();
            mapNew.putAll(this.listNew);
        }

        if (listOld != null) {
            mapOld = new Map<Id, npe03__Recurring_Donation__c>();
            mapOld.putAll(this.listOld);
        }

        // After INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterInsert) {
            if(!isAfterInsertActionPass) {
            }
        }
        // After UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterUpdate) {
            if(!isAfterUpdateActionPass) {
                changedPledgeStatus();
            }
        }
        // After DELETE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterDelete) {
            if(!isAfterDeleteActionPass) {
                // 필요 시 추후 로직 기재
            }
        }
    }

    private void changedPledgeStatus() {
        if (listNew == null || mapOld == null) return;

        try {
            Set<String> terminatedStatuses = new Set<String>{
                    'Burnt', 'Rejected_Burnt', 'Rejected', 'Cancelled_Burnt', 'Cancelled', 'Paused'
            };

            Set<Id> mandateIds = new Set<Id>();
            for (npe03__Recurring_Donation__c pledge : listNew) {
                if (pledge.sescore__Mandate__c != null) {
                    mandateIds.add(pledge.sescore__Mandate__c);
                }
            }
            if (mandateIds.isEmpty()) return;

            // Mandate 조회
            Map<Id, sescore__Mandate__c> mandateMap = new Map<Id, sescore__Mandate__c>([
                    SELECT Id, sescore__Is_Active__c, sescore__Payment_Method__c, KOR_Mandate_Status__c
                    FROM sescore__Mandate__c
                    WHERE Id IN :mandateIds
            ]);

            // 관련 Gift 조회 - 일시 후원, 결제 대기
            Map<Id, List<Opportunity>> giftsByMandateId = new Map<Id, List<Opportunity>>();
            List<Opportunity> relatedGifts = [
                    SELECT Id, sescore__Opportunity_Mandate__c, KOR_Pledge_Oneoff__c, StageName
                    FROM Opportunity
                    WHERE sescore__Opportunity_Mandate__c IN :mandateIds
                    AND KOR_Pledge_Oneoff__c = 'One-off'
                    AND StageName = 'Pledged'
            ];
            for (Opportunity gift : relatedGifts) {
                Id mandateId = gift.sescore__Opportunity_Mandate__c;
                if (mandateId == null) continue;
                if (!giftsByMandateId.containsKey(mandateId)) {
                    giftsByMandateId.put(mandateId, new List<Opportunity>());
                }
                giftsByMandateId.get(mandateId).add(gift);
            }

            // 업데이트 대상 수집
            Map<Id, sescore__Mandate__c> mandatesToUpdate = new Map<Id, sescore__Mandate__c>();
            Map<Id, npe03__Recurring_Donation__c> pledgesToUpdate = new Map<Id, npe03__Recurring_Donation__c>();

            for (npe03__Recurring_Donation__c newPledge : listNew) {
                npe03__Recurring_Donation__c oldPledge = mapOld.get(newPledge.Id);
                Id mandateId = newPledge.sescore__Mandate__c;
                if (mandateId == null || !mandateMap.containsKey(mandateId)) continue;

                sescore__Mandate__c mandate = mandateMap.get(mandateId);
                String method = mandate.sescore__Payment_Method__c;
                String status = mandate.KOR_Mandate_Status__c;
                Boolean isActive = mandate.sescore__Is_Active__c;

                // Pledge 상태 업데이트
                String updatedStatus;
                if (method == 'Card' || method == 'Naver Pay') {
                    if (status == 'Enrolled') {
                        updatedStatus = 'Active';
                    } else if (status == 'Rejected') {
                        updatedStatus = 'Enrollment_Rejected';
                    }
                } else if (method == 'CMS') {
                    if (status == 'Rejected') {
                        updatedStatus = 'Enrollment_Rejected';
                    } else if (isActive && (status == 'Processing' || status == 'New')) {
                        updatedStatus = 'Enrollment_In_Progress';
                    } else if (status == 'Enrolled') {
                        updatedStatus = 'Active';
                    }
                }

                if (updatedStatus != null && newPledge.npsp__Status__c != updatedStatus) {
                    npe03__Recurring_Donation__c updatedPledge = new npe03__Recurring_Donation__c(
                            Id = newPledge.Id,
                            npsp__Status__c = updatedStatus
                    );
                    pledgesToUpdate.put(updatedPledge.Id, updatedPledge);
                }

                // 종료 상태로 변경된 경우 Mandate 비활성화
                Boolean isTerminated = oldPledge != null &&
                        oldPledge.npsp__Status__c != newPledge.npsp__Status__c &&
                        terminatedStatuses.contains(newPledge.npsp__Status__c);
                Boolean hasRelatedGift = giftsByMandateId.containsKey(mandateId);

                if (isTerminated && !hasRelatedGift && mandate.sescore__Is_Active__c == true) {
                    sescore__Mandate__c updatedMandate = new sescore__Mandate__c(
                            Id = mandate.Id,
                            sescore__Is_Active__c = false
                    );
                    mandatesToUpdate.put(updatedMandate.Id, updatedMandate);
                }
            }

            // 4. DML 실행
            if (!pledgesToUpdate.isEmpty()) {
                System.debug('pledgesToUpdate : ' + pledgesToUpdate);
                update pledgesToUpdate.values();
            }
            if (!mandatesToUpdate.isEmpty()) {
                System.debug('mandatesToUpdate : ' + mandatesToUpdate);
                update mandatesToUpdate.values();
            }

        } catch(Exception e) {
            System.debug('changedPledgeStatus 실패: ' + e.getLineNumber() + ')\n' + e.getMessage());
        }

    }

}