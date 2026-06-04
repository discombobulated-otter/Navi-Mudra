import cron from 'node-cron';
import { PrismaClient } from '@prisma/client';
import { sendEmiReminder, sendEmiOverdueEscalation } from '../services/email.service';

const prisma = new PrismaClient();

// Helper to format date consistently
const formatDate = (date: Date) => {
  return date.toLocaleDateString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric'
  });
};

// Helper to mask loan ID
const maskLoanId = (id: string) => {
  if (id.length < 8) return id;
  const parts = id.split('-');
  const lastPart = parts.length > 0 ? parts[parts.length - 1] : id.slice(-4);
  return `****-****-****-${lastPart.toUpperCase()}`;
};

export const initEmiReminderJob = () => {
  // Run every day at 8:00 AM
  // Note: For testing, you might want to run this every minute: '* * * * *'
  cron.schedule('0 8 * * *', async () => {
    console.log('Running daily EMI reminder and escalation job...');
    
    try {
      const today = new Date();
      today.setHours(0, 0, 0, 0);

      const in3Days = new Date(today);
      in3Days.setDate(today.getDate() + 3);
      
      const in1Day = new Date(today);
      in1Day.setDate(today.getDate() + 1);

      const yesterday = new Date(today);
      yesterday.setDate(today.getDate() - 1);

      // Fetch all upcoming EMIs
      const emis = await prisma.eMIEntry.findMany({
        where: {
          status: 'upcoming'
        },
        include: {
          loan: {
            include: {
              borrower: {
                include: {
                  user: true
                }
              },
              application: {
                include: {
                  loanProduct: true
                }
              }
            }
          }
        }
      });

      for (const emi of emis) {
        const dueDate = new Date(emi.dueDate);
        dueDate.setHours(0, 0, 0, 0);

        const diffTime = dueDate.getTime() - today.getTime();
        const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
        
        const borrower = emi.loan.borrower;
        // Skip if borrower account has been anonymized/deleted
        if (!borrower) continue;
        const user = borrower.user;
        const loanProduct = emi.loan.application.loanProduct;
        const maskedId = maskLoanId(emi.loan.id);

        if (diffDays === 3 || diffDays === 1) {
          // Send Upcoming Reminder
          await sendEmiReminder(
            user.email,
            borrower.firstName,
            emi.amount,
            formatDate(emi.dueDate),
            maskedId
          );
          
          // Create in-app notification
          await prisma.notification.create({
            data: {
              recipientId: user.id,
              type: 'emi_reminder',
              title: 'Upcoming EMI Reminder',
              message: `Your EMI of ₹${emi.amount.toFixed(2)} for loan ${maskedId} is due on ${formatDate(emi.dueDate)}.`
            }
          });
          
          console.log(`Sent EMI reminder to ${user.email} for loan ${maskedId}`);
          
        } else if (diffDays === -1) {
          // Send Overdue Escalation (Missed by exactly 24 hours/1 day)
          
          // Calculate late fee (e.g., using penaltyRate from product, minimum ₹500)
          const penaltyRate = loanProduct.penaltyRate || 2;
          let lateFee = emi.amount * (penaltyRate / 100);
          if (lateFee < 500) lateFee = 500;
          
          // Update EMI to overdue and apply late fee
          await prisma.eMIEntry.update({
            where: { id: emi.id },
            data: {
              status: 'overdue',
              lateFee: lateFee,
              pendingAmount: emi.amount + lateFee
            }
          });

          // Send Overdue Email
          await sendEmiOverdueEscalation(
            user.email,
            borrower.firstName,
            emi.amount,
            formatDate(emi.dueDate),
            lateFee,
            maskedId
          );
          
          // Create in-app notification
          await prisma.notification.create({
            data: {
              recipientId: user.id,
              type: 'general', // Or create 'overdue' type if schema allows. Falling back to general.
              title: 'URGENT: EMI Overdue',
              message: `Your EMI of ₹${emi.amount.toFixed(2)} is overdue! A late fee of ₹${lateFee.toFixed(2)} has been applied.`
            }
          });
          
          console.log(`Sent EMI OVERDUE escalation to ${user.email} for loan ${maskedId}`);
        }
      }
      
    } catch (error) {
      console.error('Error running EMI reminder job:', error);
    }
  });
};
