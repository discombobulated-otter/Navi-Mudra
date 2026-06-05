import { GoogleGenAI } from '@google/genai';
import { env } from '../config/env';
import { ApiError } from '../utils/ApiError';

// Initialize the Google Gen AI client. It automatically picks up GEMINI_API_KEY from environment variables
// If an API key is not present, we will gracefully fallback to a mocked response.
const hasApiKey = !!process.env.GEMINI_API_KEY;
let ai: GoogleGenAI | null = null;

if (hasApiKey) {
  try {
    ai = new GoogleGenAI({});
  } catch (err) {
    console.error('Failed to initialize Google Gen AI client:', err);
  }
}

export interface RiskProfileDocument {
  documentType: string;
  name: string;
  documentUrl: string;
}

export interface RiskProfileData {
  loanType: string;
  amount: number;
  creditScore: number;
  incomeStability: string;
  repaymentHistory: string;
  debtToIncomeRatio: number;
  existingLoans: number;
  riskScore: number;
  productBaseRate: number;
  penaltyRate: number;
  documents?: RiskProfileDocument[];
}

export interface AiSuggestion {
  suggestedRate: number;
  explanation: string;
  aiFailed?: boolean;
}

export const suggestInterestRate = async (profile: RiskProfileData): Promise<AiSuggestion> => {
  const minRate = profile.productBaseRate; 
  const maxRate = profile.productBaseRate + profile.penaltyRate; 

  if (!ai || !hasApiKey) {
    // Graceful fallback for development if API key is missing
    // Distribute mock rate between minRate and maxRate based on riskScore (0 to 100)
    let mockRate = minRate + ((profile.riskScore / 100.0) * profile.penaltyRate);
    // Round to 1 decimal place
    mockRate = Math.round(mockRate * 10) / 10;
    mockRate = Math.min(Math.max(mockRate, minRate), maxRate);
    
    let docExplanation = "";
    if (profile.documents && profile.documents.length > 0) {
      docExplanation = ` (Reviewed ${profile.documents.length} document(s): ${profile.documents.map(d => d.documentType).join(', ')})`;
    }
    
    return {
      suggestedRate: mockRate,
      explanation: `Based on standard heuristics, the borrower's risk profile resulted in this suggested rate within allowed product limits.${docExplanation}`,
      aiFailed: true
    };
  }

  const prompt = `
You are a senior banking risk analyst AI. Based on the following borrower risk profile and their uploaded documents, suggest an optimal interest rate for their loan.
CRITICAL INSTRUCTION: The standard base interest rate for this product is ${profile.productBaseRate}%.
You MUST suggest a rate strictly between ${minRate}% and ${maxRate}%. 
Do not suggest a rate outside of this range under any circumstances.
Return ONLY a valid JSON object with exactly two keys: "suggestedRate" (a number, representing the percentage, e.g., 9.5) and "explanation" (a brief 1-2 sentence string explaining why, including specific details/findings found in the uploaded documents). Do not wrap the JSON in markdown code blocks.

Borrower Profile:
- Loan Type: ${profile.loanType}
- Loan Amount: ${profile.amount}
- Credit Score: ${profile.creditScore} (Higher is better, usually 300-900)
- Income Stability: ${profile.incomeStability}
- Repayment History: ${profile.repaymentHistory}
- Debt-to-Income Ratio: ${profile.debtToIncomeRatio}
- Existing Loans: ${profile.existingLoans}
- Computed Risk Score: ${profile.riskScore} (0-100, lower is safer)

Attached Documents:
${profile.documents?.map((doc, idx) => `- Document #${idx + 1}: ${doc.documentType} (File: ${doc.name})`).join('\n') || 'None'}
`;

  const contents: any[] = [prompt];

  if (profile.documents && profile.documents.length > 0) {
    for (const doc of profile.documents) {
      try {
        const response = await fetch(doc.documentUrl);
        if (!response.ok) {
          console.warn(`Failed to download document from URL: ${doc.documentUrl}`);
          continue;
        }
        const arrayBuffer = await response.arrayBuffer();
        const buffer = Buffer.from(arrayBuffer);
        const base64Data = buffer.toString('base64');
        
        const ext = (doc.name || doc.documentUrl).split('.').pop()?.toLowerCase();
        let mimeType = 'image/jpeg';
        if (ext === 'pdf') mimeType = 'application/pdf';
        else if (ext === 'png') mimeType = 'image/png';
        else if (ext === 'webp') mimeType = 'image/webp';
        else if (ext === 'gif') mimeType = 'image/gif';
        
        contents.push({
          inlineData: {
            data: base64Data,
            mimeType: mimeType
          }
        });
      } catch (err) {
        console.error(`Error downloading or encoding document ${doc.name}:`, err);
      }
    }
  }

  try {
    const response = await ai.models.generateContent({
      model: 'gemini-2.5-flash',
      contents: contents,
      config: {
          responseMimeType: 'application/json',
      }
    });

    const text = response.text;
    if (!text) {
      throw new Error('Empty response from model');
    }

    const result = JSON.parse(text) as AiSuggestion;
    return result;
  } catch (error) {
    console.error('Error generating AI interest rate suggestion, falling back to mock:', error);
    let mockRate = minRate + ((profile.riskScore / 100.0) * profile.penaltyRate);
    mockRate = Math.round(mockRate * 10) / 10;
    mockRate = Math.min(Math.max(mockRate, minRate), maxRate);
    
    let docExplanation = "";
    if (profile.documents && profile.documents.length > 0) {
      docExplanation = ` (Reviewed ${profile.documents.length} document(s): ${profile.documents.map(d => d.documentType).join(', ')})`;
    }
    
    return {
      suggestedRate: mockRate,
      explanation: `Based on standard heuristics, the borrower's risk profile resulted in this suggested rate within allowed product limits.${docExplanation}`,
      aiFailed: true
    };
  }
};

export interface AiRiskAssessment {
  riskScore: number;
  explanation: string;
  aiFailed?: boolean;
}

export const assessRiskProfile = async (profile: Omit<RiskProfileData, 'riskScore' | 'productBaseRate' | 'penaltyRate'>): Promise<AiRiskAssessment> => {
  // 1. ALWAYS compute risk score using heuristics
  // Base risk score centered around 50
  let computedRiskScore = 50;
  
  const safeCreditScore = profile.creditScore || 650;
  const safeDti = profile.debtToIncomeRatio || 0.35;

  // Dynamic Credit Score adjustment (Center ~675)
  // Higher score = lower risk (subtracts from 50)
  // Lower score = higher risk (adds to 50)
  const creditDiff = 675 - safeCreditScore;
  computedRiskScore += Math.round(creditDiff * 0.15);
  
  // Dynamic DTI adjustment (Center ~0.35)
  // Higher DTI = higher risk
  const dtiDiff = safeDti - 0.35;
  computedRiskScore += Math.round(dtiDiff * 60);

  // Apply floor and ceiling
  computedRiskScore = Math.min(Math.max(computedRiskScore, 0), 100);

  // 2. Prepare mock explanation fallback
  let docExplanation = "";
  if (profile.documents && profile.documents.length > 0) {
    docExplanation = ` (Reviewed ${profile.documents.length} document(s): ${profile.documents.map(d => d.documentType).join(', ')})`;
  }

  if (!ai || !hasApiKey) {
    return {
      riskScore: computedRiskScore,
      explanation: `Standard heuristic assessment based on the borrower's profile and financial indicators.${docExplanation}`,
      aiFailed: true
    };
  }

  // 3. Ask Gemini for an explanation ONLY
  const prompt = `
You are a senior banking risk analyst AI. The borrower's computed risk score is ${computedRiskScore} out of 100 (where 0 is EXTREMELY SAFE/LOW RISK and 100 is EXTREMELY RISKY/HIGH RISK).
Based on this score, the following borrower profile, and their uploaded documents, provide a brief 1-2 sentence explanation of the risk factors.
Return ONLY a valid JSON object with exactly one key: "explanation". Do not wrap the JSON in markdown code blocks.

Borrower Profile:
- Loan Type: ${profile.loanType}
- Loan Amount: ${profile.amount}
- Credit Score: ${profile.creditScore} (Higher is better, usually 300-900)
- Income Stability: ${profile.incomeStability}
- Repayment History: ${profile.repaymentHistory}
- Debt-to-Income Ratio: ${profile.debtToIncomeRatio}
- Existing Loans: ${profile.existingLoans}

Attached Documents:
${profile.documents?.map((doc, idx) => `- Document #${idx + 1}: ${doc.documentType} (File: ${doc.name})`).join('\n') || 'None'}
`;

  const contents: any[] = [prompt];

  if (profile.documents && profile.documents.length > 0) {
    for (const doc of profile.documents) {
      try {
        const response = await fetch(doc.documentUrl);
        if (!response.ok) {
          console.warn(`Failed to download document from URL: ${doc.documentUrl}`);
          continue;
        }
        const arrayBuffer = await response.arrayBuffer();
        const buffer = Buffer.from(arrayBuffer);
        const base64Data = buffer.toString('base64');
        
        const ext = (doc.name || doc.documentUrl).split('.').pop()?.toLowerCase();
        let mimeType = 'image/jpeg';
        if (ext === 'pdf') mimeType = 'application/pdf';
        else if (ext === 'png') mimeType = 'image/png';
        else if (ext === 'webp') mimeType = 'image/webp';
        else if (ext === 'gif') mimeType = 'image/gif';
        
        contents.push({
          inlineData: {
            data: base64Data,
            mimeType: mimeType
          }
        });
      } catch (err) {
        console.error(`Error downloading or encoding document ${doc.name}:`, err);
      }
    }
  }

  try {
    const response = await ai.models.generateContent({
      model: 'gemini-2.5-flash',
      contents: contents,
      config: {
          responseMimeType: 'application/json',
      }
    });

    const text = response.text;
    if (!text) {
      throw new Error('Empty response from model');
    }

    const result = JSON.parse(text) as { explanation: string };
    return {
      riskScore: computedRiskScore,
      explanation: result.explanation
    };
  } catch (error) {
    console.error('Error generating AI risk explanation, falling back to mock:', error);
    return {
      riskScore: computedRiskScore,
      explanation: `Standard heuristic assessment based on the borrower's profile and financial indicators.${docExplanation}`,
      aiFailed: true
    };
  }
};

