public with sharing class CaseTrackerController {

    @AuraEnabled(cacheable=true)
    public static List<CaseRow> getCases(String ownerId) {
        // Fetch cases owned by the given user (defaults to running user)
        Id resolvedOwner = String.isBlank(ownerId)
            ? UserInfo.getUserId()
            : (Id) ownerId;

        List<Case> cases = [
            SELECT Id,
                   CaseNumber,
                   Subject,
                   Status,
                   CreatedDate,
                   Difficulty__c
            FROM   Case
            WHERE  OwnerId = :resolvedOwner
            ORDER BY CreatedDate ASC
            LIMIT  200
        ];

        if (cases.isEmpty()) {
            return new List<CaseRow>();
        }

        // Collect case Ids for sub-queries
        Set<Id> caseIds = new Map<Id, Case>(cases).keySet();

        // Aggregate time from CaseTime__c (the CaseTimes object)
        Map<Id, Decimal> timeByCase = new Map<Id, Decimal>();
        for (AggregateResult ar : [
            SELECT Case__c caseId, SUM(Aggr_Time_Spent__c) total
            FROM   CaseTime__c
            WHERE  Case__c IN :caseIds
            GROUP BY Case__c
        ]) {
            timeByCase.put(
                (Id) ar.get('caseId'),
                (Decimal) ar.get('total')
            );
        }

        // Count email / chatter responses per case
        Map<Id, Integer> responseByCase = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT ParentId caseId, COUNT(Id) cnt
            FROM   EmailMessage
            WHERE  ParentId IN :caseIds
              AND  Incoming = false
            GROUP BY ParentId
        ]) {
            responseByCase.put(
                (Id) ar.get('caseId'),
                Integer.valueOf(ar.get('cnt'))
            );
        }

        // Build rows
        List<CaseRow> rows = new List<CaseRow>();
        Integer seq = 1;
        for (Case c : cases) {
            CaseRow row      = new CaseRow();
            row.sNo          = seq++;
            row.caseId       = c.Id;
            row.caseNumber   = c.CaseNumber;
            row.ticketLink   = '/lightning/r/Case/' + c.Id + '/view';
            row.dateValue    = c.CreatedDate.dateGmt().format();
            row.connector    = c.Subject;
            row.status       = c.Status;
            row.timeSpent    = timeByCase.containsKey(c.Id)
                                   ? timeByCase.get(c.Id).intValue()
                                   : 0;
            row.responses    = responseByCase.containsKey(c.Id)
                                   ? responseByCase.get(c.Id)
                                   : 0;
            row.difficulty   = c.Difficulty__c;
            rows.add(row);
        }
        return rows;
    }

    // DTO
    public class CaseRow {
        @AuraEnabled public Integer sNo;
        @AuraEnabled public String  caseId;
        @AuraEnabled public String  caseNumber;
        @AuraEnabled public String  ticketLink;
        @AuraEnabled public String  dateValue;
        @AuraEnabled public String  connector;
        @AuraEnabled public String  status;
        @AuraEnabled public Integer timeSpent;
        @AuraEnabled public Integer responses;
        @AuraEnabled public String  difficulty;
    }
}
