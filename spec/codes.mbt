///|
/// All 23 NACHA Standard Entry Class (SEC) codes defined in the 2024 NACHA Operating Rules.
#derive(Debug, Eq)
pub(all) enum SecCode {
  Ack
  Adv
  Arc
  Atx
  Boc
  Ccd
  Cie
  Cor
  Ctx
  Dne
  Enr
  Iat
  Mte
  Pop
  Pos
  Ppd
  Rck
  Shr
  Tel
  Trc
  Trx
  Web
  Xck
}

///|
/// Parse a 3-letter NACHA Standard Entry Class code.
pub fn SecCode::parse(s : String) -> SecCode? {
  match s {
    "ACK" => Some(Ack)
    "ADV" => Some(Adv)
    "ARC" => Some(Arc)
    "ATX" => Some(Atx)
    "BOC" => Some(Boc)
    "CCD" => Some(Ccd)
    "CIE" => Some(Cie)
    "COR" => Some(Cor)
    "CTX" => Some(Ctx)
    "DNE" => Some(Dne)
    "ENR" => Some(Enr)
    "IAT" => Some(Iat)
    "MTE" => Some(Mte)
    "POP" => Some(Pop)
    "POS" => Some(Pos)
    "PPD" => Some(Ppd)
    "RCK" => Some(Rck)
    "SHR" => Some(Shr)
    "TEL" => Some(Tel)
    "TRC" => Some(Trc)
    "TRX" => Some(Trx)
    "WEB" => Some(Web)
    "XCK" => Some(Xck)
    _ => None
  }
}

///|
/// Format the canonical 3-letter NACHA SEC code string.
pub fn SecCode::as_str(self : SecCode) -> String {
  match self {
    Ack => "ACK"
    Adv => "ADV"
    Arc => "ARC"
    Atx => "ATX"
    Boc => "BOC"
    Ccd => "CCD"
    Cie => "CIE"
    Cor => "COR"
    Ctx => "CTX"
    Dne => "DNE"
    Enr => "ENR"
    Iat => "IAT"
    Mte => "MTE"
    Pop => "POP"
    Pos => "POS"
    Ppd => "PPD"
    Rck => "RCK"
    Shr => "SHR"
    Tel => "TEL"
    Trc => "TRC"
    Trx => "TRX"
    Web => "WEB"
    Xck => "XCK"
  }
}

///|
/// Human-readable description for each NACHA SEC code.
pub fn SecCode::description(self : SecCode) -> String {
  match self {
    Ack => "ACH Payment Acknowledgment"
    Adv => "Automated Accounting Advice"
    Arc => "Accounts Receivable Entry"
    Atx => "Financial EDI Acknowledgment"
    Boc => "Back Office Conversion Entry"
    Ccd => "Corporate Credit or Debit Entry"
    Cie => "Customer Initiated Entry"
    Cor => "Automated Notification of Change"
    Ctx => "Corporate Trade Exchange"
    Dne => "Death Notification Entry"
    Enr => "Automated Enrollment Entry"
    Iat => "International ACH Transaction"
    Mte => "Machine Transfer Entry"
    Pop => "Point-of-Purchase Entry"
    Pos => "Point-of-Sale Entry"
    Ppd => "Prearranged Payment and Deposit Entry"
    Rck => "Re-presented Check Entry"
    Shr => "Shared Network Transaction"
    Tel => "Telephone-Initiated Entry"
    Trc => "Check Truncation Entry"
    Trx => "Check Truncation Entry Exchange"
    Web => "Internet-Initiated / Mobile Entry"
    Xck => "Destroyed Check Entry"
  }
}

///|
/// Batch Service Class Code (positions 02-04 of Record Type 5 & 8).
#derive(Debug, Eq)
pub(all) enum ServiceClass {
  Mixed // 200: ACH Entries Mixed Debits and Credits
  CreditsOnly // 220: ACH Credits Only
  DebitsOnly // 225: ACH Debits Only
  AutomatedAccountingAdvice // 280: ACH Automated Accounting Advices (ADV)
}

///|
pub fn ServiceClass::parse(code : Int32) -> ServiceClass? {
  match code {
    200 => Some(Mixed)
    220 => Some(CreditsOnly)
    225 => Some(DebitsOnly)
    280 => Some(AutomatedAccountingAdvice)
    _ => None
  }
}

///|
pub fn ServiceClass::code(self : ServiceClass) -> Int32 {
  match self {
    Mixed => 200
    CreditsOnly => 220
    DebitsOnly => 225
    AutomatedAccountingAdvice => 280
  }
}

///|
/// Direction and settlement nature of a NACHA Entry Detail Transaction Code.
#derive(Debug, Eq)
pub(all) enum TransactionKind {
  Credit
  Debit
  PrenoteCredit
  PrenoteDebit
  ZeroDollarCredit
  ZeroDollarDebit
  ReturnOrNocCredit
  ReturnOrNocDebit
  AdvCredit
  AdvDebit
}

///|
/// Metadata for a valid NACHA Transaction Code.
#derive(Debug, Eq)
pub struct TransactionCodeInfo {
  code : Int32
  account_type : String
  kind : TransactionKind
  description : String
}

///|
/// Look up a NACHA Entry Detail Transaction Code (Checking, Savings, GL, Loan, ADV).
pub fn lookup_transaction_code(code : Int32) -> TransactionCodeInfo? {
  match code {
    // Checking Account (21-29)
    21 =>
      Some({
        code: 21,
        account_type: "checking",
        kind: ReturnOrNocCredit,
        description: "Checking Return or NOC Credit",
      })
    22 =>
      Some({
        code: 22,
        account_type: "checking",
        kind: Credit,
        description: "Checking Credit (Deposit)",
      })
    23 =>
      Some({
        code: 23,
        account_type: "checking",
        kind: PrenoteCredit,
        description: "Checking Credit Prenotification",
      })
    24 =>
      Some({
        code: 24,
        account_type: "checking",
        kind: ZeroDollarCredit,
        description: "Checking Zero-Dollar Credit with Remittance",
      })
    26 =>
      Some({
        code: 26,
        account_type: "checking",
        kind: ReturnOrNocDebit,
        description: "Checking Return or NOC Debit",
      })
    27 =>
      Some({
        code: 27,
        account_type: "checking",
        kind: Debit,
        description: "Checking Debit (Withdrawal)",
      })
    28 =>
      Some({
        code: 28,
        account_type: "checking",
        kind: PrenoteDebit,
        description: "Checking Debit Prenotification",
      })
    29 =>
      Some({
        code: 29,
        account_type: "checking",
        kind: ZeroDollarDebit,
        description: "Checking Zero-Dollar Debit with Remittance",
      })
    // Savings Account (31-39)
    31 =>
      Some({
        code: 31,
        account_type: "savings",
        kind: ReturnOrNocCredit,
        description: "Savings Return or NOC Credit",
      })
    32 =>
      Some({
        code: 32,
        account_type: "savings",
        kind: Credit,
        description: "Savings Credit (Deposit)",
      })
    33 =>
      Some({
        code: 33,
        account_type: "savings",
        kind: PrenoteCredit,
        description: "Savings Credit Prenotification",
      })
    34 =>
      Some({
        code: 34,
        account_type: "savings",
        kind: ZeroDollarCredit,
        description: "Savings Zero-Dollar Credit with Remittance",
      })
    36 =>
      Some({
        code: 36,
        account_type: "savings",
        kind: ReturnOrNocDebit,
        description: "Savings Return or NOC Debit",
      })
    37 =>
      Some({
        code: 37,
        account_type: "savings",
        kind: Debit,
        description: "Savings Debit (Withdrawal)",
      })
    38 =>
      Some({
        code: 38,
        account_type: "savings",
        kind: PrenoteDebit,
        description: "Savings Debit Prenotification",
      })
    39 =>
      Some({
        code: 39,
        account_type: "savings",
        kind: ZeroDollarDebit,
        description: "Savings Zero-Dollar Debit with Remittance",
      })
    // General Ledger Account (41-49)
    41 =>
      Some({
        code: 41,
        account_type: "gl",
        kind: ReturnOrNocCredit,
        description: "GL Return or NOC Credit",
      })
    42 =>
      Some({
        code: 42,
        account_type: "gl",
        kind: Credit,
        description: "GL Credit",
      })
    43 =>
      Some({
        code: 43,
        account_type: "gl",
        kind: PrenoteCredit,
        description: "GL Credit Prenotification",
      })
    44 =>
      Some({
        code: 44,
        account_type: "gl",
        kind: ZeroDollarCredit,
        description: "GL Zero-Dollar Credit with Remittance",
      })
    46 =>
      Some({
        code: 46,
        account_type: "gl",
        kind: ReturnOrNocDebit,
        description: "GL Return or NOC Debit",
      })
    47 =>
      Some({
        code: 47,
        account_type: "gl",
        kind: Debit,
        description: "GL Debit",
      })
    48 =>
      Some({
        code: 48,
        account_type: "gl",
        kind: PrenoteDebit,
        description: "GL Debit Prenotification",
      })
    49 =>
      Some({
        code: 49,
        account_type: "gl",
        kind: ZeroDollarDebit,
        description: "GL Zero-Dollar Debit with Remittance",
      })
    // Loan Account (51-56)
    51 =>
      Some({
        code: 51,
        account_type: "loan",
        kind: ReturnOrNocCredit,
        description: "Loan Return or NOC Credit",
      })
    52 =>
      Some({
        code: 52,
        account_type: "loan",
        kind: Credit,
        description: "Loan Credit",
      })
    53 =>
      Some({
        code: 53,
        account_type: "loan",
        kind: PrenoteCredit,
        description: "Loan Credit Prenotification",
      })
    54 =>
      Some({
        code: 54,
        account_type: "loan",
        kind: ZeroDollarCredit,
        description: "Loan Zero-Dollar Credit with Remittance",
      })
    55 =>
      Some({
        code: 55,
        account_type: "loan",
        kind: Debit,
        description: "Loan Debit (Reversal)",
      })
    56 =>
      Some({
        code: 56,
        account_type: "loan",
        kind: PrenoteDebit,
        description: "Loan Debit Prenotification",
      })
    // Automated Accounting Advice (81-88)
    81 =>
      Some({
        code: 81,
        account_type: "adv",
        kind: AdvCredit,
        description: "Credit for ACH Debits Originated",
      })
    82 =>
      Some({
        code: 82,
        account_type: "adv",
        kind: AdvDebit,
        description: "Debit for ACH Credits Originated",
      })
    83 =>
      Some({
        code: 83,
        account_type: "adv",
        kind: AdvCredit,
        description: "Credit for ACH Credits Received",
      })
    84 =>
      Some({
        code: 84,
        account_type: "adv",
        kind: AdvDebit,
        description: "Debit for ACH Debits Received",
      })
    85 =>
      Some({
        code: 85,
        account_type: "adv",
        kind: AdvCredit,
        description: "Credit for ACH Credits in Rejected Batches",
      })
    86 =>
      Some({
        code: 86,
        account_type: "adv",
        kind: AdvDebit,
        description: "Debit for ACH Debits in Rejected Batches",
      })
    87 =>
      Some({
        code: 87,
        account_type: "adv",
        kind: AdvCredit,
        description: "Summary Credit for Respondent",
      })
    88 =>
      Some({
        code: 88,
        account_type: "adv",
        kind: AdvDebit,
        description: "Summary Debit for Respondent",
      })
    _ => None
  }
}

///|
pub fn is_credit_tx(code : Int32) -> Bool {
  match lookup_transaction_code(code) {
    Some(info) =>
      match info.kind {
        Credit
        | PrenoteCredit
        | ZeroDollarCredit
        | ReturnOrNocCredit
        | AdvCredit => true
        _ => false
      }
    None => false
  }
}

///|
pub fn is_debit_tx(code : Int32) -> Bool {
  match lookup_transaction_code(code) {
    Some(info) =>
      match info.kind {
        Debit | PrenoteDebit | ZeroDollarDebit | ReturnOrNocDebit | AdvDebit =>
          true
        _ => false
      }
    None => false
  }
}

///|
pub fn is_prenote_tx(code : Int32) -> Bool {
  match lookup_transaction_code(code) {
    Some(info) =>
      match info.kind {
        PrenoteCredit | PrenoteDebit => true
        _ => false
      }
    None => false
  }
}

///|
pub fn is_zero_dollar_tx(code : Int32) -> Bool {
  match lookup_transaction_code(code) {
    Some(info) =>
      match info.kind {
        ZeroDollarCredit | ZeroDollarDebit => true
        _ => false
      }
    None => false
  }
}

///|
pub fn is_return_or_noc_tx(code : Int32) -> Bool {
  match lookup_transaction_code(code) {
    Some(info) =>
      match info.kind {
        ReturnOrNocCredit | ReturnOrNocDebit => true
        _ => false
      }
    None => false
  }
}

///|
pub fn is_adv_tx(code : Int32) -> Bool {
  match lookup_transaction_code(code) {
    Some(info) =>
      match info.kind {
        AdvCredit | AdvDebit => true
        _ => false
      }
    None => false
  }
}

///|
/// Return or Notification of Change (NOC) code descriptor.
#derive(Debug, Eq)
pub struct CodeDescription {
  code : String
  title : String
  category : String
}

///|
/// Look up any NACHA Return Reason Code (R01-R53 standard, R61-R70 dishonored, R71-R77 contested, R80-R85 IAT).
pub fn lookup_return_code(code : String) -> CodeDescription? {
  match code {
    "R01" => Some({ code, title: "Insufficient Funds", category: "return", })
    "R02" => Some({ code, title: "Account Closed", category: "return", })
    "R03" =>
      Some({
        code,
        title: "No Account / Unable to Locate Account",
        category: "return",
      })
    "R04" =>
      Some({
        code,
        title: "Invalid Account Number Structure",
        category: "return",
      })
    "R05" =>
      Some({
        code,
        title: "Unauthorized Debit to Consumer Account Using Corporate SEC Code",
        category: "return",
      })
    "R06" =>
      Some({ code, title: "Returned per ODFI's Request", category: "return", })
    "R07" =>
      Some({
        code,
        title: "Authorization Revoked by Customer",
        category: "return",
      })
    "R08" => Some({ code, title: "Payment Stopped", category: "return", })
    "R09" => Some({ code, title: "Uncollected Funds", category: "return", })
    "R10" =>
      Some({
        code,
        title: "Customer Advises Originator is Not Known or Not Authorized",
        category: "return",
      })
    "R11" =>
      Some({
        code,
        title: "Customer Advises Entry Not in Accordance with Authorization",
        category: "return",
      })
    "R12" =>
      Some({ code, title: "Account Sold to Another DFI", category: "return", })
    "R13" =>
      Some({ code, title: "Invalid ACH Routing Number", category: "return", })
    "R14" =>
      Some({
        code,
        title: "Representative Payee Deceased or Unable to Continue",
        category: "return",
      })
    "R15" =>
      Some({
        code,
        title: "Beneficiary or Account Holder Deceased",
        category: "return",
      })
    "R16" =>
      Some({
        code,
        title: "Account Frozen / Entry Returned Per OFAC Instruction",
        category: "return",
      })
    "R17" =>
      Some({ code, title: "File Record Edit Criteria", category: "return", })
    "R18" =>
      Some({ code, title: "Improper Effective Entry Date", category: "return", })
    "R19" => Some({ code, title: "Amount Field Error", category: "return", })
    "R20" =>
      Some({ code, title: "Non-Transaction Account", category: "return", })
    "R21" =>
      Some({
        code,
        title: "Invalid Company Identification",
        category: "return",
      })
    "R22" =>
      Some({ code, title: "Invalid Individual ID Number", category: "return", })
    "R23" =>
      Some({
        code,
        title: "Credit Entry Refused by Receiver",
        category: "return",
      })
    "R24" => Some({ code, title: "Duplicate Entry", category: "return", })
    "R25" => Some({ code, title: "Addenda Error", category: "return", })
    "R26" => Some({ code, title: "Mandatory Field Error", category: "return", })
    "R27" => Some({ code, title: "Trace Number Error", category: "return", })
    "R28" =>
      Some({
        code,
        title: "Routing Number Check Digit Error",
        category: "return",
      })
    "R29" =>
      Some({
        code,
        title: "Corporate Customer Advises Not Authorized",
        category: "return",
      })
    "R30" =>
      Some({
        code,
        title: "RDFI Not Participant in Check Truncation Program",
        category: "return",
      })
    "R31" =>
      Some({
        code,
        title: "Permissible Return Entry (CCD and CTX only)",
        category: "return",
      })
    "R32" => Some({ code, title: "RDFI Non-Settlement", category: "return", })
    "R33" => Some({ code, title: "Return of XCK Entry", category: "return", })
    "R34" =>
      Some({ code, title: "Limited Participation DFI", category: "return", })
    "R35" =>
      Some({
        code,
        title: "Return of Improper Debit Entry",
        category: "return",
      })
    "R36" =>
      Some({
        code,
        title: "Return of Improper Credit Entry",
        category: "return",
      })
    "R37" =>
      Some({
        code,
        title: "Source Document Presented for Payment",
        category: "return",
      })
    "R38" =>
      Some({
        code,
        title: "Stop Payment on Source Document",
        category: "return",
      })
    "R39" =>
      Some({ code, title: "Improper Source Document", category: "return", })
    "R40" =>
      Some({
        code,
        title: "Return of ENR Entry by Federal Government Agency",
        category: "return",
      })
    "R41" =>
      Some({
        code,
        title: "Invalid Transaction Code (ENR)",
        category: "return",
      })
    "R42" =>
      Some({
        code,
        title: "Routing Number / Check Digit Error (ENR)",
        category: "return",
      })
    "R43" =>
      Some({
        code,
        title: "Invalid DFI Account Number (ENR)",
        category: "return",
      })
    "R44" =>
      Some({
        code,
        title: "Invalid Individual ID Number / Identification (ENR)",
        category: "return",
      })
    "R45" =>
      Some({
        code,
        title: "Invalid Individual Name / Company Name (ENR)",
        category: "return",
      })
    "R46" =>
      Some({
        code,
        title: "Invalid Representative Payee Indicator (ENR)",
        category: "return",
      })
    "R47" =>
      Some({ code, title: "Duplicate Enrollment (ENR)", category: "return", })
    "R50" =>
      Some({
        code,
        title: "State Law Affecting RCK Acceptance",
        category: "return",
      })
    "R51" =>
      Some({
        code,
        title: "Item Related to RCK Entry is Ineligible or RCK Entry is Improper",
        category: "return",
      })
    "R52" =>
      Some({
        code,
        title: "Stop Payment on Item Related to RCK Entry",
        category: "return",
      })
    "R53" =>
      Some({
        code,
        title: "Item and RCK Entry Presented for Payment",
        category: "return",
      })
    // Dishonored Return Reason Codes (R61-R70)
    "R61" =>
      Some({ code, title: "Misrouted Return", category: "dishonored_return", })
    "R62" =>
      Some({
        code,
        title: "Return of Erroneous or Reversing Debit",
        category: "dishonored_return",
      })
    "R67" =>
      Some({ code, title: "Duplicate Return", category: "dishonored_return", })
    "R68" =>
      Some({ code, title: "Untimely Return", category: "dishonored_return", })
    "R69" =>
      Some({ code, title: "Field Error(s)", category: "dishonored_return", })
    "R70" =>
      Some({
        code,
        title: "Permissible Return Entry Not Accepted / Return Not Requested by ODFI",
        category: "dishonored_return",
      })
    // Contested Dishonored Return Reason Codes (R71-R77)
    "R71" =>
      Some({
        code,
        title: "Misrouted Dishonored Return",
        category: "contested_return",
      })
    "R72" =>
      Some({
        code,
        title: "Untimely Dishonored Return",
        category: "contested_return",
      })
    "R73" =>
      Some({
        code,
        title: "Timely Original Return",
        category: "contested_return",
      })
    "R74" =>
      Some({ code, title: "Corrected Return", category: "contested_return", })
    "R75" =>
      Some({
        code,
        title: "Return Not a Duplicate",
        category: "contested_return",
      })
    "R76" =>
      Some({ code, title: "No Errors Found", category: "contested_return", })
    "R77" =>
      Some({
        code,
        title: "Non-Acceptance of R62 Dishonored Return",
        category: "contested_return",
      })
    // IAT Return Reason Codes (R80-R85)
    "R80" =>
      Some({ code, title: "IAT Entry Coding Error", category: "iat_return", })
    "R81" =>
      Some({
        code,
        title: "Non-Participant in IAT Program",
        category: "iat_return",
      })
    "R82" =>
      Some({
        code,
        title: "Invalid Foreign Receiving DFI Identification",
        category: "iat_return",
      })
    "R83" =>
      Some({
        code,
        title: "Foreign Receiving DFI Unable to Settle",
        category: "iat_return",
      })
    "R84" =>
      Some({
        code,
        title: "Entry Not Processed by Gateway",
        category: "iat_return",
      })
    "R85" =>
      Some({
        code,
        title: "Incorrectly Coded Outbound International Payment",
        category: "iat_return",
      })
    _ => None
  }
}

///|
/// Look up any NACHA Notification of Change (C01-C13) or Refused COR (C61-C69) code.
pub fn lookup_noc_code(code : String) -> CodeDescription? {
  match code {
    "C01" =>
      Some({ code, title: "Incorrect DFI Account Number", category: "noc", })
    "C02" => Some({ code, title: "Incorrect Routing Number", category: "noc", })
    "C03" =>
      Some({
        code,
        title: "Incorrect Routing Number and Incorrect DFI Account Number",
        category: "noc",
      })
    "C04" =>
      Some({
        code,
        title: "Incorrect Individual Name / Receiving Company Name",
        category: "noc",
      })
    "C05" =>
      Some({ code, title: "Incorrect Transaction Code", category: "noc", })
    "C06" =>
      Some({
        code,
        title: "Incorrect DFI Account Number and Incorrect Transaction Code",
        category: "noc",
      })
    "C07" =>
      Some({
        code,
        title: "Incorrect Routing Number, DFI Account Number, and Transaction Code",
        category: "noc",
      })
    "C08" =>
      Some({
        code,
        title: "Incorrect Foreign Receiving DFI Identification (IAT Only)",
        category: "noc",
      })
    "C09" =>
      Some({
        code,
        title: "Incorrect Individual Identification Number",
        category: "noc",
      })
    "C10" => Some({ code, title: "Incorrect Company Name", category: "noc", })
    "C11" =>
      Some({ code, title: "Incorrect Company Identification", category: "noc", })
    "C12" =>
      Some({
        code,
        title: "Incorrect Company Name and Company Identification",
        category: "noc",
      })
    "C13" => Some({ code, title: "Addenda Format Error", category: "noc", })
    // Refused COR Codes (C61-C69)
    "C61" =>
      Some({
        code,
        title: "Misrouted Notification of Change",
        category: "refused_cor",
      })
    "C62" =>
      Some({ code, title: "Incorrect Trace Number", category: "refused_cor", })
    "C63" =>
      Some({
        code,
        title: "Incorrect Company Identification Number",
        category: "refused_cor",
      })
    "C64" =>
      Some({
        code,
        title: "Incorrect Identification Number",
        category: "refused_cor",
      })
    "C65" =>
      Some({
        code,
        title: "Incorrectly Formatted Corrected Data",
        category: "refused_cor",
      })
    "C66" =>
      Some({
        code,
        title: "Incorrect Discretionary Data",
        category: "refused_cor",
      })
    "C67" =>
      Some({
        code,
        title: "Routing Number Not from Original Entry Detail",
        category: "refused_cor",
      })
    "C68" =>
      Some({
        code,
        title: "DFI Account Number Not from Original Entry Detail",
        category: "refused_cor",
      })
    "C69" =>
      Some({
        code,
        title: "Incorrect Transaction Code",
        category: "refused_cor",
      })
    _ => None
  }
}
