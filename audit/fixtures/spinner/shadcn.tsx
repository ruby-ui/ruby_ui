import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import { Spinner } from "@/components/ui/spinner"

export default function SpinnerFixture() {
  return (
    <div className="flex items-center gap-6" data-audit-trigger="">
      <Spinner />
      <Spinner className="size-6" />
      <Button disabled>
        <Spinner data-icon="inline-start" /> Submit
      </Button>
      <Badge>
        <Spinner data-icon="inline-start" />
        Syncing
      </Badge>
    </div>
  )
}
