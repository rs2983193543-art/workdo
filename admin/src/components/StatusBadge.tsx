interface StatusBadgeProps {
  status: string;
}

const STYLE_MAP: Record<string, string> = {
  verified: 'bg-[#EBF1EC] text-[#3F7D58] border-[#C5DBC9]',
  paid: 'bg-[#EBF1EC] text-[#3F7D58] border-[#C5DBC9]',
  job_completed: 'bg-[#EBF1EC] text-[#3F7D58] border-[#C5DBC9]',
  resolved: 'bg-[#EBF1EC] text-[#3F7D58] border-[#C5DBC9]',
  picked_up: 'bg-[#EBF1EC] text-[#3F7D58] border-[#C5DBC9]',
  pending: 'bg-[#FFF5E8] text-[#B86E18] border-[#F0D7B4]',
  under_review: 'bg-[#FFF5E8] text-[#B86E18] border-[#F0D7B4]',
  matching: 'bg-[#FCEEE8] text-[#D96B43] border-[#F2CBBF]',
  negotiating: 'bg-[#FCEEE8] text-[#D96B43] border-[#F2CBBF]',
  material_pickup_pending: 'bg-[#FFF5E8] text-[#B86E18] border-[#F0D7B4]',
  worker_assigned: 'bg-[#EFECE6] text-[#5C4D42] border-[#DBD2C5]',
  worker_on_the_way: 'bg-[#EFECE6] text-[#5C4D42] border-[#DBD2C5]',
  arrived: 'bg-[#EFECE6] text-[#5C4D42] border-[#DBD2C5]',
  job_started: 'bg-[#FCEEE8] text-[#C25932] border-[#EABBAE]',
  generated: 'bg-[#FFF5E8] text-[#B86E18] border-[#F0D7B4]',
  worker_confirmed: 'bg-[#FCEEE8] text-[#D96B43] border-[#F2CBBF]',
  rejected: 'bg-[#FDF0ED] text-[#C84B31] border-[#EFC2B8]',
  cancelled: 'bg-[#FDF0ED] text-[#C84B31] border-[#EFC2B8]',
  failed: 'bg-[#FDF0ED] text-[#C84B31] border-[#EFC2B8]',
  suspended: 'bg-[#FDF0ED] text-[#C84B31] border-[#EFC2B8]',
  expired: 'bg-[#F2ECE1] text-[#787067] border-[#E6DFD3]',
  open: 'bg-[#FCEEE8] text-[#D96B43] border-[#F2CBBF]',
};

export function StatusBadge({ status }: StatusBadgeProps) {
  const key = status.toLowerCase();
  const classes = STYLE_MAP[key] || 'bg-sand text-taupe border-borderWarm';
  return (
    <span className={`inline-flex items-center px-2.5 py-0.5 rounded-md text-xs font-medium border ${classes}`}>
      {status.replace(/_/g, ' ').toUpperCase()}
    </span>
  );
}
